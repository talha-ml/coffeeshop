import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/coffee_model.dart';

class DataSeeder {
  // Rich menu of premium coffees for offline and local fallback
  static final List<Map<String, dynamic>> rawCoffeeList = [
    {
      'id': 'doodh_patti_1',
      'name': 'Signature Milk Tea',
      'description': 'Strong, rich black tea leaves slowly simmered in fresh full-fat milk, infused with aromatic cardamoms. A signature recipe for a perfect boost.',
      'price': 180.00,
      'imageUrl': 'https://images.unsplash.com/photo-1597481499750-3e6b22637e12?w=500&q=80',
      'rating': 4.9,
      'category': 'Chai',
    },
    {
      'id': 'kashmiri_1',
      'name': 'Kashmiri Pink Tea',
      'description': 'Traditional pink tea slow-brewed with Kashmiri green tea leaves, cardamoms, and star anise, topped with a generous garnish of crushed almonds and pistachios.',
      'price': 280.00,
      'imageUrl': 'https://images.unsplash.com/photo-1576092768241-dec231879fc3?w=500&q=80',
      'rating': 4.8,
      'category': 'Chai',
    },
    {
      'id': 'zafrani_1',
      'name': 'Zafrani Saffron Coffee',
      'description': 'A premium luxury brew of double espresso shots infused with hand-selected saffron threads and finished with delicate flakes of real edible gold.',
      'price': 550.00,
      'imageUrl': 'https://images.unsplash.com/photo-1541167760496-1628856ab772?w=500&q=80',
      'rating': 4.9,
      'category': 'Espresso',
    },
    {
      'id': 'elaichi_1',
      'name': 'Cardamom Cafe Latte',
      'description': 'Freshly pulled espresso combined with smooth velvety steamed milk, infused with crushed green cardamom pods and sweetened with a touch of condensed milk.',
      'price': 420.00,
      'imageUrl': 'https://images.unsplash.com/photo-1509042239860-f550ce710b93?w=500&q=80',
      'rating': 4.7,
      'category': 'Latte',
    },
    {
      'id': 'kahwa_1',
      'name': 'Traditional Green Tea',
      'description': 'Light green tea brewed with cardamoms, mint leaves, and sweet jasmine flowers, served with a fresh slice of lemon for an authentic experience.',
      'price': 220.00,
      'imageUrl': 'https://images.unsplash.com/photo-1571935441005-467042f13020?w=500&q=80',
      'rating': 4.6,
      'category': 'Kahwa',
    },
    {
      'id': 'capp_1',
      'name': 'Premium Cappuccino',
      'description': 'A rich shot of premium espresso layered under dense, luxurious milk foam and velvety steamed milk. Dusted with dark organic cocoa and ground cinnamon.',
      'price': 390.00,
      'imageUrl': 'https://images.unsplash.com/photo-1534778101976-62847782c213?w=500&q=80',
      'rating': 4.7,
      'category': 'Cappuccino',
    },
    {
      'id': 'macch_2',
      'name': 'Caramel Macchiato',
      'description': 'Freshly steamed milk with sweet vanilla syrup, marked with intense espresso shots and finished with a heavy crosshatch drizzle of buttery caramel.',
      'price': 480.00,
      'imageUrl': 'https://images.unsplash.com/photo-1485808191679-5f86510681a2?w=500&q=80',
      'rating': 4.9,
      'category': 'Macchiato',
    },
    {
      'id': 'affo_1',
      'name': 'Classic Affogato',
      'description': 'A decadent fusion dessert. A double scoop of premium, creamy vanilla bean ice cream drowned in a hot, freshly extracted double shot of dark espresso.',
      'price': 450.00,
      'imageUrl': 'https://images.unsplash.com/photo-1594756202469-9ff9799b2e4e?w=500&q=80',
      'rating': 4.8,
      'category': 'Espresso',
    }
  ];

  static List<Coffee> get localCoffees {
    return rawCoffeeList.map((data) {
      return Coffee(
        id: data['id'],
        name: data['name'],
        description: data['description'],
        price: data['price'],
        imageUrl: data['imageUrl'],
        rating: data['rating'],
        category: data['category'],
      );
    }).toList();
  }

  static Future<void> seedCoffeeData() async {
    try {
      final CollectionReference coffees = FirebaseFirestore.instance.collection('coffees');

      final snapshot = await coffees.get();
      if (snapshot.docs.isNotEmpty) {
        debugPrint("Data already exists in Firestore. Skipping seeding.");
        return;
      }

      for (var coffee in rawCoffeeList) {
        final Map<String, dynamic> firestoreMap = Map.from(coffee)..remove('id');
        await coffees.add(firestoreMap);
      }
      
      debugPrint("Coffee data seeded successfully!");
    } catch (e) {
      debugPrint("Seeding failed: $e");
    }
  }
}
