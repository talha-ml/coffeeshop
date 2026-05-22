import 'package:flutter/material.dart';
import '../models/coffee_model.dart';

class CartItem {
  final Coffee coffee;
  int quantity;
  final String size; // 'S', 'M', 'L'
  final List<String> addOns; // e.g. ['Oat Milk', 'Extra Shot']
  final double customUnitPrice; // Calculated base price + size + addOns

  CartItem({
    required this.coffee,
    this.quantity = 1,
    required this.size,
    required this.addOns,
    required this.customUnitPrice,
  });
}

class CartProvider with ChangeNotifier {
  final Map<String, CartItem> _items = {};

  Map<String, CartItem> get items => _items;

  int get totalItemCount {
    int total = 0;
    _items.forEach((key, item) {
      total += item.quantity;
    });
    return total;
  }

  double get totalAmount {
    double total = 0.0;
    _items.forEach((key, cartItem) {
      total += cartItem.customUnitPrice * cartItem.quantity;
    });
    return total;
  }

  // Generates a unique key based on coffee ID and selected customizations
  String _generateCartKey(String coffeeId, String size, List<String> addOns) {
    final sortedAddOns = List<String>.from(addOns)..sort();
    return "${coffeeId}_${size}_${sortedAddOns.join('_')}";
  }

  void addToCart(Coffee coffee, {String size = 'M', List<String> addOns = const [], double customUnitPrice = 0.0}) {
    // If unit price is not supplied, use default coffee price
    final double finalPrice = customUnitPrice > 0.0 ? customUnitPrice : coffee.price;
    final String cartKey = _generateCartKey(coffee.id, size, addOns);

    if (_items.containsKey(cartKey)) {
      _items[cartKey]!.quantity += 1;
    } else {
      _items[cartKey] = CartItem(
        coffee: coffee,
        size: size,
        addOns: addOns,
        customUnitPrice: finalPrice,
      );
    }
    notifyListeners();
  }

  void incrementQuantity(String cartKey) {
    if (_items.containsKey(cartKey)) {
      _items[cartKey]!.quantity += 1;
      notifyListeners();
    }
  }

  void decrementQuantity(String cartKey) {
    if (_items.containsKey(cartKey)) {
      if (_items[cartKey]!.quantity > 1) {
        _items[cartKey]!.quantity -= 1;
      } else {
        _items.remove(cartKey);
      }
      notifyListeners();
    }
  }

  void removeItem(String cartKey) {
    _items.remove(cartKey);
    notifyListeners();
  }

  void clearCart() {
    _items.clear();
    notifyListeners();
  }
}
