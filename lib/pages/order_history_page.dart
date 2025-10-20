// Paste this code into lib/pages/order_history_page.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/order_model.dart' as app_order; // Use prefix

class OrderHistoryPage extends StatelessWidget {
  const OrderHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    final Stream<QuerySnapshot> ordersStream = user != null
        ? FirebaseFirestore.instance
            .collection('orders')
            .where('userId', isEqualTo: user.uid)
            .orderBy('orderDate', descending: true)
            .snapshots()
        : Stream.empty();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Order History'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: ordersStream,
        builder: (context, snapshot) {
          if (user == null) {
            return const Center(child: Text('Please log in to see your orders.'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                'You have not placed any orders yet.',
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final doc = snapshot.data!.docs[index];
              final order = app_order.Order.fromSnapshot(doc);
              return _buildOrderHistoryCard(context, order); // Pass context
            },
          );
        },
      ),
    );
  }

  // Helper widget - Accepts BuildContext
  Widget _buildOrderHistoryCard(BuildContext context, app_order.Order order) {
    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 16.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Order #${order.id.substring(0, 6)}...',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(
                  '₹${order.totalPrice.toStringAsFixed(2)}',
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.green),
                ),
              ],
            ),
            const Divider(height: 20),
            Text(
              'Placed on: ${MaterialLocalizations.of(context).formatShortDate(order.orderDate)}',
              style: const TextStyle(fontSize: 16, color: Colors.black54),
            ),
            const SizedBox(height: 12),
            const Text(
              'Items:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            ...order.items.map((item) {
                 if (item is Map) {
                   return Text('- ${item['name'] ?? 'Unknown Item'}');
                 }
                 return const Text('- Invalid item data');
             }).toList(),
            const Divider(height: 20),
            Chip(
              label: Text(
                order.status.name.toUpperCase(), // Use .name to get enum string
              ),
              backgroundColor: _getStatusColor(order.status),
              labelStyle: const TextStyle(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  // --- CORRECTED Helper function ---
  // Uses lowercase enum values defined in the OrderStatus enum
  Color _getStatusColor(app_order.OrderStatus status) {
    switch (status) {
      case app_order.OrderStatus.pending:   // CORRECTED: lowercase
        return Colors.orange;
      case app_order.OrderStatus.shipped:   // CORRECTED: lowercase
        return Colors.blue;
      case app_order.OrderStatus.delivered: // CORRECTED: lowercase
        return Colors.green;
      case app_order.OrderStatus.cancelled: // CORRECTED: lowercase
        return Colors.red;
      // Default case can be added for robustness if needed
      // default:
      //   return Colors.grey;
    }
  }
}