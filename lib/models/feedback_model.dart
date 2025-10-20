// Paste this code into lib/models/feedback_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

// Feedback Message class
class FeedbackMessage {
  final String id;
  final String userId;
  final String customerName;
  final String message;
  final DateTime date;
  bool hasReplied;
  final String? adminReply; // <-- NEW: Optional field for admin's reply

  FeedbackMessage({
    required this.id, required this.userId, required this.customerName,
    required this.message, required this.date, this.hasReplied = false,
    this.adminReply, // <-- NEW
  });

  factory FeedbackMessage.fromSnapshot(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return FeedbackMessage(
      id: doc.id, userId: data['userId'] ?? '', customerName: data['customerName'] ?? 'Anonymous',
      message: data['message'] ?? '', date: (data['date'] as Timestamp).toDate(),
      hasReplied: data['hasReplied'] ?? false,
      adminReply: data['adminReply'], // <-- NEW: Read reply from Firestore
    );
  }
}

// ProductReviewInfo class (keep as is for now, will be replaced later)
class ProductReviewInfo {
  final String productName;
  final double rating;
  final int reviewCount;
  ProductReviewInfo({ required this.productName, required this.rating, required this.reviewCount, });
}
final List<ProductReviewInfo> dummyReviews = [ /* ... keep dummy data for now ... */ ];
// --- PASTE UNCHANGED dummyReviews List Here ---
/*
final List<ProductReviewInfo> dummyReviews = [
  ProductReviewInfo( productName: 'Designer Silk Saree', rating: 4.9, reviewCount: 45,),
  ProductReviewInfo( productName: 'Bridal Lehenga Choli', rating: 4.8, reviewCount: 32,),
  ProductReviewInfo( productName: 'Elegant Red Kurti', rating: 4.5, reviewCount: 68,),
  ProductReviewInfo( productName: 'Royal Blue Sherwani', rating: 4.2, reviewCount: 18,),
  ProductReviewInfo( productName: 'Custom Blouse Stitching', rating: 5.0, reviewCount: 15,),
];
*/