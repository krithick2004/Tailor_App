// Paste this code into lib/models/order_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

// Use lowerCamelCase for enum values
enum OrderStatus { pending, shipped, delivered, cancelled }

class Order {
  final String id;
  final String customerName;
  final String customerPhone;
  final List<dynamic> items; // Keep as dynamic for flexibility from Firestore
  final double totalPrice;
  final OrderStatus status;
  final DateTime orderDate;

  Order({
    required this.id,
    required this.customerName,
    required this.customerPhone,
    required this.items,
    required this.totalPrice,
    required this.status,
    required this.orderDate,
  });

  factory Order.fromSnapshot(DocumentSnapshot doc) {
    // Use try-catch for robust parsing
    try {
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

      // Safely parse status string (default to pending)
      String statusString = (data['status'] as String?)?.toLowerCase() ?? 'pending';
      OrderStatus status = OrderStatus.values.firstWhere(
        (e) => e.name == statusString,
        orElse: () {
          print("!!! Warning: Unknown status '$statusString' found for order ${doc.id}. Defaulting to pending.");
          return OrderStatus.pending; // Fallback
        },
      );

      // Safely parse date (default to now if missing/invalid)
      DateTime orderDate = DateTime.now(); // Default
      if (data['orderDate'] is Timestamp) {
         orderDate = (data['orderDate'] as Timestamp).toDate();
      } else {
         print("!!! Warning: Missing or invalid orderDate for order ${doc.id}. Using current time.");
      }


      return Order(
        id: doc.id,
        customerName: data['customerName'] as String? ?? 'N/A', // Safe casting
        customerPhone: data['customerPhone'] as String? ?? 'N/A', // Safe casting
        items: data['items'] as List<dynamic>? ?? [],          // Safe casting
        totalPrice: (data['totalPrice'] as num?)?.toDouble() ?? 0.0, // Safe casting
        status: status,
        orderDate: orderDate,
      );
    } catch (e) {
       print("!!! CRITICAL ERROR parsing order ${doc.id}: $e");
       // Return a default/error state Order object
       return Order(id: doc.id, customerName: 'Error', customerPhone: 'Error', items: [], totalPrice: 0.0, status: OrderStatus.pending, orderDate: DateTime.now());
    }
  }
}