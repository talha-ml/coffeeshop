import 'dart:math';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/coffee_model.dart';
import 'data_seeder.dart';

class DatabaseService {
  // Static stream controllers so all instances share local state & notifications
  static final _profileController = StreamController<DocumentSnapshot?>.broadcast();
  static final _vouchersController = StreamController<List<Map<String, dynamic>>>.broadcast();
  static final _notificationsController = StreamController<List<Map<String, dynamic>>>.broadcast();
  static final _ordersController = StreamController<List<Map<String, dynamic>>>.broadcast();
  static final _transactionsController = StreamController<List<Map<String, dynamic>>>.broadcast();
  static final _favoritesController = StreamController<List<String>>.broadcast();
  static final Map<String, StreamController<List<Map<String, dynamic>>>> _reviewsControllers = {};

  FirebaseFirestore? get _db {
    try {
      if (Firebase.apps.isNotEmpty) {
        return FirebaseFirestore.instance;
      }
    } catch (_) {}
    return null;
  }

  String? get _uid {
    try {
      if (Firebase.apps.isNotEmpty) {
        return FirebaseAuth.instance.currentUser?.uid;
      }
    } catch (_) {}
    return null;
  }

  // --- Executive Coffee Menu ---
  Stream<List<Coffee>> getCoffees() {
    final firestore = _db;
    if (firestore == null) return Stream.value(DataSeeder.localCoffees);
    
    return firestore.collection('coffees').snapshots().map((snapshot) {
      if (snapshot.docs.isEmpty) return DataSeeder.localCoffees;
      return snapshot.docs.map((doc) => Coffee.fromFirestore(doc.data(), doc.id)).toList();
    }).handleError((_) => DataSeeder.localCoffees);
  }

  Stream<List<Coffee>> getCoffeesByCategory(String category) {
    if (category == 'All') return getCoffees();
    final firestore = _db;
    if (firestore == null) {
      return Stream.value(DataSeeder.localCoffees.where((c) => c.category == category).toList());
    }
    
    return firestore
        .collection('coffees')
        .where('category', isEqualTo: category)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) {
        return DataSeeder.localCoffees.where((c) => c.category == category).toList();
      }
      return snapshot.docs.map((doc) => Coffee.fromFirestore(doc.data(), doc.id)).toList();
    }).handleError((_) => DataSeeder.localCoffees.where((c) => c.category == category).toList());
  }

  // --- User Profile & Rewards ---
  Future<void> saveUserProfile({
    required String name,
    required String bio,
    required String location,
  }) async {
    final firestore = _db;
    final uid = _uid;
    
    // Always save locally first
    final prefs = await SharedPreferences.getInstance();
    final dataStr = prefs.getString('local_user_profile');
    Map<String, dynamic> data = {};
    if (dataStr != null) {
      try {
        data = jsonDecode(dataStr) as Map<String, dynamic>;
      } catch (_) {}
    }
    data['name'] = name;
    data['bio'] = bio;
    data['location'] = location;
    data['referralCode'] ??= "GOLD-${Random().nextInt(9999).toString().padLeft(4, '0')}";
    await prefs.setString('local_user_profile', jsonEncode(data));
    await prefs.setString('last_user_name', name); // Set dynamic login greeting
    _emitLocalProfile();

    if (firestore != null && uid != null) {
      try {
        await firestore.collection('users').doc(uid).set({
          'name': name,
          'bio': bio,
          'location': location,
          'referralCode': data['referralCode'],
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint("Firestore saveUserProfile failed: $e");
      }
    }
  }

  Stream<DocumentSnapshot?> getUserProfile() {
    final firestore = _db;
    final uid = _uid;
    if (firestore == null || uid == null) {
      _emitLocalProfile();
      return _profileController.stream;
    }
    return firestore.collection('users').doc(uid).snapshots();
  }

  Future<Map<String, dynamic>> getUserProfileOnce() async {
    final prefs = await SharedPreferences.getInstance();
    final dataStr = prefs.getString('local_user_profile');
    if (dataStr == null) return {'name': 'Guest', 'bio': 'Elite Coffee Enthusiast'};
    try {
      return Map<String, dynamic>.from(jsonDecode(dataStr));
    } catch (_) {
      return {'name': 'Guest', 'bio': 'Elite Coffee Enthusiast'};
    }
  }

  Future<void> _emitLocalProfile() async {
    final data = await getUserProfileOnce();
    _profileController.add(MockDocumentSnapshot('guest_user', data));
  }

  Future<void> updateLoyaltyBeans(int additionalBeans) async {
    final firestore = _db;
    final uid = _uid;

    final prefs = await SharedPreferences.getInstance();
    final dataStr = prefs.getString('local_user_profile');
    Map<String, dynamic> data = {};
    if (dataStr != null) {
      try {
        data = jsonDecode(dataStr) as Map<String, dynamic>;
      } catch (_) {}
    }
    final int current = data['beans'] ?? 0;
    data['beans'] = current + additionalBeans;
    await prefs.setString('local_user_profile', jsonEncode(data));
    _emitLocalProfile();

    if (firestore != null && uid != null) {
      try {
        await firestore.collection('users').doc(uid).set({
          'beans': FieldValue.increment(additionalBeans),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint("Firestore updateLoyaltyBeans failed: $e");
      }
    }
  }

  // --- Talha Pay Wallet ---
  Future<void> topUpWallet(double amount) async {
    final firestore = _db;
    final uid = _uid;

    final prefs = await SharedPreferences.getInstance();
    final dataStr = prefs.getString('local_user_profile');
    Map<String, dynamic> data = {};
    if (dataStr != null) {
      try {
        data = jsonDecode(dataStr) as Map<String, dynamic>;
      } catch (_) {}
    }
    final double currentBal = (data['walletBalance'] ?? 0.0).toDouble();
    data['walletBalance'] = currentBal + amount;
    await prefs.setString('local_user_profile', jsonEncode(data));
    
    // Save transaction locally
    final transStr = prefs.getString('local_transactions') ?? '[]';
    List<dynamic> trans = [];
    try {
      trans = jsonDecode(transStr) as List;
    } catch (_) {}
    trans.insert(0, {
      'amount': amount,
      'type': 'Credit',
      'title': 'Wallet Top Up',
      'timestamp': DateTime.now().toIso8601String(),
    });
    await prefs.setString('local_transactions', jsonEncode(trans));

    _emitLocalProfile();
    _emitLocalTransactions();

    if (firestore != null && uid != null) {
      try {
        final batch = firestore.batch();
        final userRef = firestore.collection('users').doc(uid);
        batch.set(userRef, {'walletBalance': FieldValue.increment(amount)}, SetOptions(merge: true));

        final transRef = userRef.collection('transactions').doc();
        batch.set(transRef, {
          'amount': amount,
          'type': 'Credit',
          'title': 'Wallet Top Up',
          'timestamp': FieldValue.serverTimestamp(),
        });
        await batch.commit();
      } catch (e) {
        debugPrint("Firestore topUpWallet failed: $e");
      }
    }
    await addNotification("Funds Refilled", "Rs. ${amount.toStringAsFixed(0)} credited to your wallet. 💳");
  }

  Future<bool> payWithWallet(double amount) async {
    final firestore = _db;
    final uid = _uid;

    final prefs = await SharedPreferences.getInstance();
    final dataStr = prefs.getString('local_user_profile');
    Map<String, dynamic> data = {};
    if (dataStr != null) {
      try {
        data = jsonDecode(dataStr) as Map<String, dynamic>;
      } catch (_) {}
    }
    final double currentBal = (data['walletBalance'] ?? 0.0).toDouble();
    if (currentBal < amount) return false;

    data['walletBalance'] = currentBal - amount;
    await prefs.setString('local_user_profile', jsonEncode(data));

    // Save transaction locally
    final transStr = prefs.getString('local_transactions') ?? '[]';
    List<dynamic> trans = [];
    try {
      trans = jsonDecode(transStr) as List;
    } catch (_) {}
    trans.insert(0, {
      'amount': amount,
      'type': 'Debit',
      'title': 'Coffee Purchase',
      'timestamp': DateTime.now().toIso8601String(),
    });
    await prefs.setString('local_transactions', jsonEncode(trans));

    _emitLocalProfile();
    _emitLocalTransactions();

    if (firestore != null && uid != null) {
      try {
        final batch = firestore.batch();
        final userRef = firestore.collection('users').doc(uid);
        batch.update(userRef, {'walletBalance': FieldValue.increment(-amount)});

        final transRef = userRef.collection('transactions').doc();
        batch.set(transRef, {
          'amount': amount,
          'type': 'Debit',
          'title': 'Coffee Purchase',
          'timestamp': FieldValue.serverTimestamp(),
        });
        await batch.commit();
      } catch (e) {
        debugPrint("Firestore payWithWallet failed: $e");
      }
    }
    return true;
  }

  Stream<List<Map<String, dynamic>>> getWalletTransactions() {
    final firestore = _db;
    final uid = _uid;
    if (firestore == null || uid == null) {
      _emitLocalTransactions();
      return _transactionsController.stream;
    }
    return firestore
        .collection('users')
        .doc(uid)
        .collection('transactions')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList())
        .handleError((_) => <Map<String, dynamic>>[]);
  }

  Future<void> _emitLocalTransactions() async {
    final prefs = await SharedPreferences.getInstance();
    final transStr = prefs.getString('local_transactions');
    List<Map<String, dynamic>> list = [];
    if (transStr != null) {
      try {
        final decoded = jsonDecode(transStr) as List;
        list = decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      } catch (_) {}
    }
    _transactionsController.add(list);
  }

  // --- Rewards & Vouchers ---
  Future<void> issueVoucher(String code, String title, double discount) async {
    final firestore = _db;
    final uid = _uid;

    final prefs = await SharedPreferences.getInstance();
    final listStr = prefs.getString('local_vouchers') ?? '[]';
    List<dynamic> list = [];
    try {
      list = jsonDecode(listStr) as List;
    } catch (_) {}
    list.insert(0, {
      'code': code,
      'title': title,
      'discount': discount,
      'isUsed': false,
      'createdAt': DateTime.now().toIso8601String(),
    });
    await prefs.setString('local_vouchers', jsonEncode(list));
    _emitLocalVouchers();

    if (firestore != null && uid != null) {
      try {
        await firestore.collection('users').doc(uid).collection('vouchers').doc(code).set({
          'code': code,
          'title': title,
          'discount': discount,
          'isUsed': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        debugPrint("Firestore issueVoucher failed: $e");
      }
    }
    await addNotification("Voucher Unlocked", "New '$title' voucher ready for use! 🎟️");
  }

  Stream<List<Map<String, dynamic>>> getActiveVouchers() {
    final firestore = _db;
    final uid = _uid;
    if (firestore == null || uid == null) {
      _emitLocalVouchers();
      return _vouchersController.stream;
    }
    return firestore
        .collection('users')
        .doc(uid)
        .collection('vouchers')
        .where('isUsed', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList())
        .handleError((_) => <Map<String, dynamic>>[]);
  }

  Future<List<Map<String, dynamic>>> getVouchersOnce() async {
    final prefs = await SharedPreferences.getInstance();
    final listStr = prefs.getString('local_vouchers');
    if (listStr == null) return [];
    try {
      final decoded = jsonDecode(listStr) as List;
      return decoded.map((e) => Map<String, dynamic>.from(e as Map)).where((v) => v['isUsed'] == false).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _emitLocalVouchers() async {
    final list = await getVouchersOnce();
    _vouchersController.add(list);
  }

  // --- Notifications ---
  Future<void> addNotification(String title, String body) async {
    final firestore = _db;
    final uid = _uid;

    final prefs = await SharedPreferences.getInstance();
    final listStr = prefs.getString('local_notifications') ?? '[]';
    List<dynamic> list = [];
    try {
      list = jsonDecode(listStr) as List;
    } catch (_) {}
    list.insert(0, {
      'title': title,
      'body': body,
      'isRead': false,
      'timestamp': DateTime.now().toIso8601String(),
    });
    await prefs.setString('local_notifications', jsonEncode(list));
    _emitLocalNotifications();

    if (firestore != null && uid != null) {
      try {
        await firestore.collection('users').doc(uid).collection('notifications').add({
          'title': title,
          'body': body,
          'timestamp': FieldValue.serverTimestamp(),
          'isRead': false,
        });
      } catch (e) {
        debugPrint("Firestore addNotification failed: $e");
      }
    }
  }

  Stream<List<Map<String, dynamic>>> getNotifications() {
    final firestore = _db;
    final uid = _uid;
    if (firestore == null || uid == null) {
      _emitLocalNotifications();
      return _notificationsController.stream;
    }
    return firestore
        .collection('users')
        .doc(uid)
        .collection('notifications')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList())
        .handleError((_) => <Map<String, dynamic>>[]);
  }

  Future<void> _emitLocalNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final listStr = prefs.getString('local_notifications');
    List<Map<String, dynamic>> list = [];
    if (listStr != null) {
      try {
        final decoded = jsonDecode(listStr) as List;
        list = decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      } catch (_) {}
    }
    _notificationsController.add(list);
  }

  Future<void> markNotificationsAsRead() async {
    final firestore = _db;
    final uid = _uid;

    final prefs = await SharedPreferences.getInstance();
    final listStr = prefs.getString('local_notifications') ?? '[]';
    List<dynamic> list = [];
    try {
      list = jsonDecode(listStr) as List;
    } catch (_) {}
    for (var n in list) {
      n['isRead'] = true;
    }
    await prefs.setString('local_notifications', jsonEncode(list));
    _emitLocalNotifications();

    if (firestore != null && uid != null) {
      try {
        final query = await firestore.collection('users').doc(uid).collection('notifications').where('isRead', isEqualTo: false).get();
        if (query.docs.isNotEmpty) {
          final batch = firestore.batch();
          for (var doc in query.docs) {
            batch.update(doc.reference, {'isRead': true});
          }
          await batch.commit();
        }
      } catch (e) {
        debugPrint("Firestore markNotificationsAsRead failed: $e");
      }
    }
  }

  // --- Executive Orders ---
  Future<void> placeOrder(Map<String, dynamic> orderData) async {
    final firestore = _db;
    final uid = _uid;

    final prefs = await SharedPreferences.getInstance();
    final ordersStr = prefs.getString('local_orders') ?? '[]';
    List<dynamic> orders = [];
    try {
      orders = jsonDecode(ordersStr) as List;
    } catch (_) {}
    
    final newOrder = {
      ...orderData,
      'timestamp': DateTime.now().toIso8601String(),
    };
    orders.insert(0, newOrder);
    await prefs.setString('local_orders', jsonEncode(orders));
    _emitLocalOrders();

    if (orderData.containsKey('beansEarned')) {
      await updateLoyaltyBeans(orderData['beansEarned'] as int);
    }

    if (firestore != null && uid != null) {
      try {
        await firestore.collection('users').doc(uid).collection('orders').add({
          ...orderData,
          'timestamp': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        debugPrint("Firestore placeOrder failed, order saved locally: $e");
      }
    }
    await addNotification("Order Confirmed", "Your executive brew is now being prepared! ☕✨");
  }

  Stream<List<Map<String, dynamic>>> getOrderHistory() {
    final firestore = _db;
    final uid = _uid;
    if (firestore == null || uid == null) {
      _emitLocalOrders();
      return _ordersController.stream;
    }
    return firestore
        .collection('users')
        .doc(uid)
        .collection('orders')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList())
        .handleError((_) => <Map<String, dynamic>>[]);
  }

  Future<void> _emitLocalOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final listStr = prefs.getString('local_orders');
    List<Map<String, dynamic>> list = [];
    if (listStr != null) {
      try {
        final decoded = jsonDecode(listStr) as List;
        list = decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      } catch (_) {}
    }
    _ordersController.add(list);
  }

  // --- Community Reviews ---
  Future<void> addReview(String coffeeId, String userName, double rating, String comment) async {
    final firestore = _db;

    final prefs = await SharedPreferences.getInstance();
    final reviewsKey = 'local_reviews_$coffeeId';
    final reviewsStr = prefs.getString(reviewsKey) ?? '[]';
    List<dynamic> reviews = [];
    try {
      reviews = jsonDecode(reviewsStr) as List;
    } catch (_) {}

    final newReview = {
      'userName': userName,
      'rating': rating,
      'comment': comment,
      'timestamp': DateTime.now().toIso8601String(),
    };
    reviews.insert(0, newReview);
    await prefs.setString(reviewsKey, jsonEncode(reviews));
    _emitLocalReviews(coffeeId);

    if (firestore != null) {
      try {
        await firestore.collection('coffees').doc(coffeeId).collection('reviews').add({
          'userName': userName,
          'rating': rating,
          'comment': comment,
          'timestamp': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        debugPrint("Firestore addReview failed, review saved locally: $e");
      }
    }
  }

  Stream<List<Map<String, dynamic>>> getCoffeeReviews(String coffeeId) {
    final firestore = _db;
    if (firestore == null) {
      _emitLocalReviews(coffeeId);
      return _getReviewsController(coffeeId).stream;
    }
    return firestore
        .collection('coffees')
        .doc(coffeeId)
        .collection('reviews')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList())
        .handleError((_) => <Map<String, dynamic>>[]);
  }

  StreamController<List<Map<String, dynamic>>> _getReviewsController(String coffeeId) {
    if (!_reviewsControllers.containsKey(coffeeId)) {
      _reviewsControllers[coffeeId] = StreamController<List<Map<String, dynamic>>>.broadcast();
    }
    return _reviewsControllers[coffeeId]!;
  }

  Future<void> _emitLocalReviews(String coffeeId) async {
    final prefs = await SharedPreferences.getInstance();
    final reviewsKey = 'local_reviews_$coffeeId';
    final listStr = prefs.getString(reviewsKey);
    List<Map<String, dynamic>> list = [];
    if (listStr != null) {
      try {
        final decoded = jsonDecode(listStr) as List;
        list = decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      } catch (_) {}
    }
    _getReviewsController(coffeeId).add(list);
  }

  // --- Favorites Sync ---
  Stream<List<String>> getFavoriteIds() {
    final firestore = _db;
    final uid = _uid;
    if (firestore == null || uid == null) {
      _emitLocalFavorites();
      return _favoritesController.stream;
    }
    return firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((doc) {
          final data = doc.data();
          if (data == null) return <String>[];
          final List<dynamic> favs = data['favorites'] ?? [];
          return favs.cast<String>();
        })
        .handleError((_) => <String>[]);
  }

  Future<void> _emitLocalFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('local_favorites') ?? [];
    _favoritesController.add(list);
  }

  Future<void> toggleFavoriteSync(String coffeeId, bool isFavorite) async {
    final firestore = _db;
    final uid = _uid;

    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('local_favorites') ?? [];
    if (isFavorite) {
      if (!list.contains(coffeeId)) list.add(coffeeId);
    } else {
      list.remove(coffeeId);
    }
    await prefs.setStringList('local_favorites', list);
    _emitLocalFavorites();

    if (firestore != null && uid != null) {
      try {
        if (isFavorite) {
          await firestore.collection('users').doc(uid).set({
            'favorites': FieldValue.arrayUnion([coffeeId]),
          }, SetOptions(merge: true));
        } else {
          await firestore.collection('users').doc(uid).set({
            'favorites': FieldValue.arrayRemove([coffeeId]),
          }, SetOptions(merge: true));
        }
      } catch (e) {
        debugPrint("Firestore toggleFavoriteSync failed: $e");
      }
    }
  }

  // --- Voucher Alias ---
  Stream<List<Map<String, dynamic>>> getVouchers() => getActiveVouchers();

  // --- Buy Voucher with Beans ---
  Future<bool> buyVoucherWithBeans(String title, double discount, int cost) async {
    final firestore = _db;
    final uid = _uid;

    final prefs = await SharedPreferences.getInstance();
    final dataStr = prefs.getString('local_user_profile');
    Map<String, dynamic> data = {};
    if (dataStr != null) {
      try {
        data = jsonDecode(dataStr) as Map<String, dynamic>;
      } catch (_) {}
    }
    final int currentBeans = data['beans'] ?? 0;
    if (currentBeans < cost) return false;

    data['beans'] = currentBeans - cost;
    await prefs.setString('local_user_profile', jsonEncode(data));

    final code = "REWARD-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}";

    final listStr = prefs.getString('local_vouchers') ?? '[]';
    List<dynamic> list = [];
    try {
      list = jsonDecode(listStr) as List;
    } catch (_) {}
    list.insert(0, {
      'code': code,
      'title': title,
      'discount': discount,
      'isUsed': false,
      'createdAt': DateTime.now().toIso8601String(),
    });
    await prefs.setString('local_vouchers', jsonEncode(list));

    _emitLocalProfile();
    _emitLocalVouchers();

    if (firestore != null && uid != null) {
      try {
        final batch = firestore.batch();
        final userRef = firestore.collection('users').doc(uid);
        batch.update(userRef, {'beans': FieldValue.increment(-cost)});

        final voucherRef = userRef.collection('vouchers').doc(code);
        batch.set(voucherRef, {
          'code': code,
          'title': title,
          'discount': discount,
          'isUsed': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
        await batch.commit();
      } catch (e) {
        debugPrint("Firestore buyVoucherWithBeans failed: $e");
      }
    }

    await addNotification("Reward Redeemed", "'$title' voucher unlocked for $cost beans! 🎟️");
    return true;
  }
}

// --- Dynamic Mock DocumentSnapshot for compilation compatibility ---
// ignore: subtype_of_sealed_class
class MockDocumentSnapshot implements DocumentSnapshot<Map<String, dynamic>> {
  final Map<String, dynamic> _data;
  @override
  final String id;
  
  MockDocumentSnapshot(this.id, this._data);

  @override
  Map<String, dynamic>? data() => _data;

  @override
  bool get exists => true;

  @override
  dynamic operator [](Object field) => _data[field.toString()];

  @override
  dynamic get(Object field) => _data[field.toString()];

  @override
  DocumentReference<Map<String, dynamic>> get reference => throw UnimplementedError();

  @override
  SnapshotMetadata get metadata => throw UnimplementedError();
}
