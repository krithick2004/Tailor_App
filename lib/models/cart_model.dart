// Replace the code in lib/models/cart_model.dart with this

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'product_model.dart';

class CartModel extends ChangeNotifier {
  final Map<String, int> _items = {}; // Product ID -> Quantity
  bool _isLoading = true;

  Map<String, int> get items => _items;
  bool get isLoading => _isLoading;

  CartModel() {
    loadCart();
  }

  DocumentReference? _getCartRef() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return FirebaseFirestore.instance.collection('carts').doc(user.uid);
  }

  Future<void> loadCart() async {
    final cartRef = _getCartRef();
    if (cartRef == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }
    try {
      final doc = await cartRef.get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        _items.clear();
        data.forEach((productId, quantity) {
          _items[productId] = quantity as int;
        });
      }
    } catch (e) {
      print('Error loading cart: $e');
    }
    _isLoading = false;
    notifyListeners();
  }

  void add(Product product) {
    _items[product.id] = (_items[product.id] ?? 0) + 1;
    _saveCart();
    notifyListeners();
  }

  void remove(Product product) {
    _items.remove(product.id);
    _saveCart();
    notifyListeners();
  }

  void decrementQuantity(Product product) {
    if (_items.containsKey(product.id)) {
      if (_items[product.id]! > 1) {
        _items[product.id] = _items[product.id]! - 1;
      } else {
        remove(product);
      }
      _saveCart();
      notifyListeners();
    }
  }

  void clearCart() {
    _items.clear();
    _saveCart();
    notifyListeners();
  }

  Future<void> _saveCart() async {
    final cartRef = _getCartRef();
    if (cartRef != null) {
      await cartRef.set(_items);
    }
  }

  // --- NEW HELPER METHOD ---
  // Gets cart items with product details needed for placing an order
  Future<List<Map<String, dynamic>>> getCartItemsForOrder() async {
    List<Map<String, dynamic>> orderItems = [];
    for (var entry in _items.entries) {
      String productId = entry.key;
      int quantity = entry.value;
      try {
        DocumentSnapshot productDoc = await FirebaseFirestore.instance.collection('products').doc(productId).get();
        if (productDoc.exists) {
          final data = productDoc.data() as Map<String, dynamic>;
          orderItems.add({
            'productId': productId,
            'name': data['name'] ?? 'Unknown Product',
            'price': (data['price'] ?? 0.0).toDouble(),
            'quantity': quantity,
          });
        }
      } catch (e) {
        print("Error fetching product details for order: $productId, $e");
      }
    }
    return orderItems;
  }
}