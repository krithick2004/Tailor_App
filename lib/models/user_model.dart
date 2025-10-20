// Paste this code into lib/models/user_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String address; // Added address

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    this.address = '', // Default to empty string
  });

  factory UserModel.fromSnapshot(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      name: data['name'] ?? 'N/A',
      email: data['email'] ?? 'N/A',
      phone: data['phone'] ?? 'N/A',
      address: data['address'] ?? '', // Read address
    );
  }

  // Helper to convert to map for saving
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'phone': phone,
      'address': address,
      // Note: Don't usually overwrite createdAt on update
    };
  }
}