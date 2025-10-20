// Paste this code into lib/pages/cart_page.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/cart_model.dart';
import '../models/product_model.dart';
import 'product_detail_page.dart';

class CartPage extends StatefulWidget {
  const CartPage({super.key});
  @override State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  bool _isCheckingOut = false;

  Future<void> _placeOrder(CartModel cart, double totalPrice) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: Colors.red, content: Text('Please log in to checkout.'))); }
      return;
    }
    if (cart.items.isEmpty) {
       if (mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: Colors.orange, content: Text('Your cart is empty.'))); }
       return;
    }

    setState(() { _isCheckingOut = true; });

    FirebaseFirestore firestore = FirebaseFirestore.instance;

    try {
      List<Map<String, dynamic>> orderItemsDetails = await cart.getCartItemsForOrder();

      await firestore.runTransaction((transaction) async {
        List<DocumentReference> productRefs = [];
        List<int> currentQuantities = [];
        List<int> orderedQuantities = [];

        for (var item in orderItemsDetails) {
          String productId = item['productId'];
          DocumentReference productRef = firestore.collection('products').doc(productId);
          DocumentSnapshot productSnap = await transaction.get(productRef);
          if (!productSnap.exists) { throw Exception('Product ${item['name']} not found.'); }
          int currentQuantity = (productSnap.data() as Map<String, dynamic>)['quantity'] ?? 0;
          productRefs.add(productRef);
          currentQuantities.add(currentQuantity);
          orderedQuantities.add(item['quantity']);
        }

        for (int i = 0; i < productRefs.length; i++) {
          if (currentQuantities[i] < orderedQuantities[i]) {
             String productName = orderItemsDetails[i]['name'] ?? 'Unknown Product';
             throw Exception('Insufficient stock for ${productName}. Available: ${currentQuantities[i]}, Ordered: ${orderedQuantities[i]}');
          }
        }

        for (int i = 0; i < productRefs.length; i++) {
          int newQuantity = currentQuantities[i] - orderedQuantities[i];
          transaction.update(productRefs[i], {'quantity': newQuantity});
        }

        final orderData = {
          'userId': user.uid, 'customerName': user.displayName ?? user.email ?? 'N/A',
          'customerPhone': user.phoneNumber ?? 'N/A', 'items': orderItemsDetails,
          'totalPrice': totalPrice, 'status': 'pending', 'orderDate': FieldValue.serverTimestamp(),
        };
        transaction.set(firestore.collection('orders').doc(), orderData);

      }); // End Transaction

      cart.clearCart();

      if (mounted) { ScaffoldMessenger.of(context).showSnackBar( const SnackBar(backgroundColor: Colors.green, content: Text('Order placed successfully!')),); }

    } catch (e) {
      print("Error placing order: $e");
      if (mounted) { ScaffoldMessenger.of(context).showSnackBar( SnackBar(backgroundColor: Colors.red, content: Text('Failed to place order: $e')),); }
    } finally {
      if (mounted) { setState(() { _isCheckingOut = false; }); }
    }
  }


  @override
  Widget build(BuildContext context) {
    return Consumer<CartModel>(
      builder: (context, cart, child) {
        if (cart.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (cart.items.isEmpty) {
          return const Center( child: Text('Your cart is empty.', style: TextStyle(fontSize: 18, color: Colors.grey)),);
        }

        final productIds = cart.items.keys.toList();

        return Scaffold(
          body: ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: productIds.length,
            itemBuilder: (context, index) {
              String productId = productIds[index];
              int quantity = cart.items[productId]!;

              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance.collection('products').doc(productId).get(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                     return Card( margin: const EdgeInsets.symmetric(vertical: 8.0), child: Padding( padding: const EdgeInsets.all(8.0), child: Row( children: [ Container(width: 80, height: 80, color: Colors.grey[200]), const SizedBox(width: 12), Expanded( child: Column( crossAxisAlignment: CrossAxisAlignment.start, children: [ Container(height: 20, width: double.infinity, color: Colors.grey[200]), const SizedBox(height: 8), Container(height: 15, width: 100, color: Colors.grey[200]), ], ), ), ], ), ) );
                  }
                  if (snapshot.hasError || (snapshot.hasData && !snapshot.data!.exists)) {
                    return Card( margin: const EdgeInsets.symmetric(vertical: 8.0), child: ListTile( title: Text('Error: Item not found (ID: ${productId.substring(0,6)}...)'), trailing: IconButton( icon: const Icon(Icons.delete, color: Colors.red), onPressed: () { cart.items.remove(productId); cart.notifyListeners(); }, ), ), );
                  }

                  final product = Product.fromSnapshot(snapshot.data!);
                  return _buildCartItem(context, cart, product, quantity);
                },
              );
            },
          ),
          bottomNavigationBar: FutureBuilder<double>(
            future: _calculateTotalPriceAsync(cart),
            builder: (context, snapshot) {
              double totalPrice = 0.0;
              String totalText = 'Calculating...';
              if (snapshot.connectionState == ConnectionState.done) {
                 if (snapshot.hasData) { totalPrice = snapshot.data!; totalText = '₹${totalPrice.toStringAsFixed(2)}'; }
                 else if (snapshot.hasError) { totalText = 'Error'; }
              }
              return _buildBottomBar(context, cart, totalText, totalPrice);
            },
          ),
        );
      },
    );
  }

  Future<double> _calculateTotalPriceAsync(CartModel cart) async {
    double total = 0.0;
    await Future.wait(cart.items.entries.map((entry) async {
       String productId = entry.key; int quantity = entry.value;
       try { DocumentSnapshot productDoc = await FirebaseFirestore.instance.collection('products').doc(productId).get(); if (productDoc.exists) { double price = (productDoc.data() as Map<String, dynamic>)['price'] ?? 0.0; total += price * quantity; }
       } catch (e) { print("Error fetching price for $productId: $e"); }
    }));
    return total;
 }


  Widget _buildBottomBar(BuildContext context, CartModel cart, String totalText, double totalPrice) {
     return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.3), spreadRadius: 2, blurRadius: 5)]),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column( crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [ const Text('Total Price:', style: TextStyle(fontSize: 16, color: Colors.grey)), Text(totalText, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold))]),
          _isCheckingOut ? const CircularProgressIndicator() : ElevatedButton( style: ElevatedButton.styleFrom( backgroundColor: Colors.pink[300], foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16), textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),), onPressed: () => _placeOrder(cart, totalPrice), child: const Text('Checkout'),),
        ],
      ),
    );
  }

  Widget _buildCartItem(BuildContext context, CartModel cart, Product product, int quantity) {
    bool isNetworkImage = product.imageUrl.startsWith('http');
     return Card( margin: const EdgeInsets.symmetric(vertical: 8.0), child: Padding( padding: const EdgeInsets.all(8.0), child: Row( children: [ GestureDetector( onTap: () { Navigator.push(context, MaterialPageRoute(builder: (context) => ProductDetailPage(product: product))); }, child: isNetworkImage ? Image.network(product.imageUrl, width: 80, height: 80, fit: BoxFit.cover, errorBuilder: (c,e,s) => Container(width: 80, height: 80, color: Colors.grey[200], child: const Icon(Icons.error))) : Container(width: 80, height: 80, color: Colors.blue[50], child: const Icon(Icons.checkroom, size: 40, color: Colors.blueGrey)), ), const SizedBox(width: 12), Expanded( child: GestureDetector( onTap: () { Navigator.push(context, MaterialPageRoute(builder: (context) => ProductDetailPage(product: product))); }, child: Column( crossAxisAlignment: CrossAxisAlignment.start, children: [ Text(product.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)), const SizedBox(height: 4), Text('₹${product.price.toStringAsFixed(2)}', style: TextStyle(fontSize: 15, color: Colors.green[700], fontWeight: FontWeight.bold)), ], ), ), ), Row( children: [ IconButton( icon: const Icon(Icons.remove_circle_outline, size: 20), onPressed: () { cart.decrementQuantity(product); }, ), Text(quantity.toString(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)), IconButton( icon: const Icon(Icons.add_circle_outline, size: 20), onPressed: () { cart.add(product); }, ), IconButton( icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20), onPressed: () { cart.remove(product); }, ), ], ), ], ), ), );
  }
}