// Replace the code in lib/models/customer_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class Customer {
  final String uid; // User ID from Firebase Auth / Firestore doc ID
  final String name;
  final String phone;
  final String email;

  Customer({
    required this.uid,
    required this.name,
    required this.phone,
    required this.email,
  });

  // --- NEW: Factory to create from Firestore Document ---
  factory Customer.fromSnapshot(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Customer(
      uid: doc.id, // Use the document ID as UID
      name: data['name'] ?? 'N/A',
      phone: data['phone'] ?? 'N/A',
      email: data['email'] ?? 'N/A',
    );
  }
}