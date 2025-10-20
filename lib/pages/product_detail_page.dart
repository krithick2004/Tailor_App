// Paste this code into lib/pages/product_detail_page.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Keep for _submitFeedbackAndRating
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/cart_model.dart';
import '../models/product_model.dart';
import '../models/feedback_model.dart';

class ProductDetailPage extends StatefulWidget {
  final Product product;
  const ProductDetailPage({super.key, required this.product});

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  int _selectedRating = 0;
  final TextEditingController _feedbackController = TextEditingController();
  bool _isSubmitting = false;

  // --- Star Rating Builder ---
  Widget _buildStarRating() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (index) {
        return IconButton(
          icon: Icon( index < _selectedRating ? Icons.star : Icons.star_border, color: Colors.amber, size: 35,),
          onPressed: () { setState(() { _selectedRating = index + 1; }); },
        );
      }),
    );
  }

  // --- Submit Feedback Logic ---
  Future<void> _submitFeedbackAndRating() async {
     final user = FirebaseAuth.instance.currentUser;
     if (user == null) { if (!mounted) return; ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: Colors.red, content: Text('Please log in first.'))); return; }
     if (_feedbackController.text.trim().isEmpty && _selectedRating == 0) { if (!mounted) return; ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: Colors.orange, content: Text('Please provide a rating or feedback.'))); return; }
     setState(() { _isSubmitting = true; });
     try {
       if (_feedbackController.text.trim().isNotEmpty) { await FirebaseFirestore.instance.collection('feedback').add({'userId': user.uid, 'customerName': user.displayName ?? user.email ?? 'Anonymous','productId': widget.product.id, 'productName': widget.product.name, 'message': _feedbackController.text.trim(), 'date': FieldValue.serverTimestamp(), 'hasReplied': false,});}
       if (_selectedRating > 0) { final productRef = FirebaseFirestore.instance.collection('products').doc(widget.product.id); await FirebaseFirestore.instance.runTransaction((transaction) async { DocumentSnapshot snapshot = await transaction.get(productRef); if (!snapshot.exists) throw Exception("Product does not exist!"); int currentRatingCount = (snapshot.data() as Map<String, dynamic>)['ratingCount'] ?? 0; double currentTotalScore = ((snapshot.data() as Map<String, dynamic>)['totalRatingScore'] ?? 0.0).toDouble(); int newRatingCount = currentRatingCount + 1; double newTotalScore = currentTotalScore + _selectedRating; transaction.update(productRef, { 'ratingCount': newRatingCount, 'totalRatingScore': newTotalScore,});});}
       if(mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: Colors.green, content: Text('Thank you for your feedback!'),)); setState(() { _selectedRating = 0; _feedbackController.clear(); }); }
     } catch (e) { print("Error submitting feedback/rating: $e"); if(mounted){ ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: Colors.red, content: Text('Error submitting: $e'),)); }
     } finally { if(mounted){ setState(() { _isSubmitting = false; }); } }
  }


  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  // --- Build Method ---
  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final cart = Provider.of<CartModel>(context, listen: false);
    bool isNetworkImage = product.imageUrl.startsWith('http');
    bool isOutOfStock = product.quantity <= 0;

    final Stream<QuerySnapshot> feedbackStream = FirebaseFirestore.instance
        .collection('feedback').where('productId', isEqualTo: product.id)
        .orderBy('date', descending: true).snapshots();

    // Return Scaffold
    return Scaffold(
      appBar: AppBar( title: Text(product.name),),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // --- Image Display ---
            isNetworkImage
                ? Image.network(
                    product.imageUrl, // URL provided
                    height: 300, fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) { if (loadingProgress == null) return child; return Container(height: 300, alignment: Alignment.center, child: const CircularProgressIndicator()); },
                    errorBuilder: (context, error, stackTrace) => Container(height: 300, color: Colors.grey[200], child: const Icon(Icons.broken_image, size: 100, color: Colors.grey)),
                  )
                : Container(height: 300, color: Colors.blue[50], child: const Icon(Icons.checkroom, size: 150, color: Colors.blueGrey)),

            // --- Product Details ---
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                     Text(product.name, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)), const SizedBox(height: 10),
                     Text('₹${product.price.toStringAsFixed(2)}', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.green[700])), const SizedBox(height: 10),
                     Text( isOutOfStock ? 'Out of Stock' : 'Available Quantity: ${product.quantity}', style: TextStyle( fontSize: 16, fontWeight: FontWeight.w500, color: isOutOfStock ? Colors.red : Colors.black87,),),
                     const SizedBox(height: 20), const Text('Description', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)), const SizedBox(height: 8),
                     Text(product.description, style: const TextStyle(fontSize: 16, height: 1.5)),
                  ],
               ),
            ),

            // --- Feedback & Rating Submission ---
            const Divider(height: 30, thickness: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column( crossAxisAlignment: CrossAxisAlignment.start, children: [
                   const Text('Rate this product', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),), const SizedBox(height: 8),
                   _buildStarRating(), const SizedBox(height: 24),
                   const Text('Leave Feedback (Optional)', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),), const SizedBox(height: 12),
                   TextFormField( controller: _feedbackController, decoration: const InputDecoration( hintText: 'Share your thoughts...', border: OutlineInputBorder(), ), maxLines: 4,), const SizedBox(height: 16),
                   _isSubmitting ? const Center(child: CircularProgressIndicator()) : ElevatedButton( style: ElevatedButton.styleFrom( minimumSize: const Size(double.infinity, 50), textStyle: const TextStyle(fontSize: 18),), onPressed: _submitFeedbackAndRating, child: const Text('Submit Feedback & Rating'),),],),
            ),

            // --- Comments/Feedback Display ---
            const Divider(height: 30, thickness: 1),
            const Padding( padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0), child: Text( 'Customer Feedback', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),),),
            StreamBuilder<QuerySnapshot>(
               stream: feedbackStream,
               builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) { return const Center(child: Padding(padding: EdgeInsets.all(16.0), child: CircularProgressIndicator()));}
                  if (snapshot.hasError) { return Center(child: Padding(padding: const EdgeInsets.all(16.0), child: Text('Error loading feedback: ${snapshot.error}'))); }
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) { return const Center(child: Padding(padding: EdgeInsets.all(16.0), child: Text('No feedback yet for this product.'))); }

                  // Return ListView.builder
                  return ListView.builder(
                     shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), padding: const EdgeInsets.symmetric(horizontal: 16.0),
                     itemCount: snapshot.data!.docs.length,
                     itemBuilder: (context, index) {
                       final doc = snapshot.data!.docs[index];
                       final feedback = FeedbackMessage.fromSnapshot(doc);
                       return Card( margin: const EdgeInsets.only(bottom: 12.0), child: Padding( padding: const EdgeInsets.all(12.0), child: Column( crossAxisAlignment: CrossAxisAlignment.start, children: [ Text(feedback.message), const SizedBox(height: 8), Text( '- ${feedback.customerName} on ${MaterialLocalizations.of(context).formatShortDate(feedback.date)}', style: const TextStyle(fontSize: 12, color: Colors.grey),), if (feedback.adminReply != null && feedback.adminReply!.isNotEmpty) Padding( padding: const EdgeInsets.only(top: 8.0, left: 10.0), child: Container( width: double.infinity, padding: const EdgeInsets.all(8.0), decoration: BoxDecoration( color: Colors.pink[50], borderRadius: BorderRadius.circular(4), border: Border.all(color: Colors.pink[100]!)), child: Column( crossAxisAlignment: CrossAxisAlignment.start, children: [ Text("Admin Reply:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.pink[700])), Text(feedback.adminReply!), ],),),),],),),);
                     },
                  );
               }
             ),
             const SizedBox(height: 24),
          ],
        ),
      ),
      // --- Add to Cart Button ---
      bottomNavigationBar: Container(
         padding: const EdgeInsets.all(16),
         decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.3), spreadRadius: 1, blurRadius: 5)]),
         child: ElevatedButton(
            style: ElevatedButton.styleFrom( padding: const EdgeInsets.symmetric(vertical: 16), textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold), backgroundColor: isOutOfStock ? Colors.grey : Colors.pink[300], foregroundColor: Colors.white,),
            onPressed: isOutOfStock ? null : () { cart.add(product); ScaffoldMessenger.of(context).showSnackBar( SnackBar( content: Text('Added ${product.name} to cart!'), duration: const Duration(seconds: 1),),); },
            child: Text(isOutOfStock ? 'Out of Stock' : 'Add to Cart'),
         ),
      ),
    ); // End Scaffold return
  }
} // End State class