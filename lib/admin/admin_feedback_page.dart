// Paste this code into lib/admin/admin_feedback_page.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/feedback_model.dart';
import '../models/product_model.dart';

class AdminFeedbackPage extends StatefulWidget {
  const AdminFeedbackPage({super.key});

  @override
  State<AdminFeedbackPage> createState() => _AdminFeedbackPageState();
}

class _AdminFeedbackPageState extends State<AdminFeedbackPage>
    with SingleTickerProviderStateMixin {

  Future<void> _addAdminReply(String feedbackId, String replyText) async {
    if (replyText.trim().isEmpty) return;
    try {
      await FirebaseFirestore.instance .collection('feedback') .doc(feedbackId) .update({ 'adminReply': replyText.trim(), 'hasReplied': true, });
      if(mounted) Navigator.of(context).pop();
    } catch (e) {
      print("Error adding reply: $e");
      if(mounted){ ScaffoldMessenger.of(context).showSnackBar( SnackBar(backgroundColor: Colors.red, content: Text('Error adding reply: $e')),); }
    }
  }

  void _showReplyDialog(FeedbackMessage feedback) {
     final replyController = TextEditingController(text: feedback.adminReply ?? '');
     showDialog( context: context, builder: (ctx) => AlertDialog( title: const Text('Reply to Feedback'), content: Column( mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [ Text('From: ${feedback.customerName}', style: const TextStyle(fontWeight: FontWeight.bold)), const SizedBox(height: 8), Text('Message: ${feedback.message}', style: const TextStyle(fontStyle: FontStyle.italic)), const SizedBox(height: 16), TextField( controller: replyController, decoration: const InputDecoration( labelText: 'Your Reply', border: OutlineInputBorder(),), maxLines: 3,),],), actions: [ TextButton( child: const Text('Cancel'), onPressed: () => Navigator.of(ctx).pop(),), ElevatedButton( child: const Text('Send Reply'), onPressed: () => _addAdminReply(feedback.id, replyController.text),),],),);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold( // Added Scaffold
      body: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            const TabBar(
              labelColor: Colors.pink, unselectedLabelColor: Colors.grey, indicatorColor: Colors.pink,
              tabs: [ Tab(text: 'Feedback Messages'), Tab(text: 'Product Reviews'), ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _buildFeedbackTab(),
                  _buildReviewsTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Feedback Tab ---
  Widget _buildFeedbackTab() {
    final Stream<QuerySnapshot> feedbackStream = FirebaseFirestore.instance
        .collection('feedback').orderBy('date', descending: true).snapshots();
    // Explicitly return the StreamBuilder
    return StreamBuilder<QuerySnapshot>(
        stream: feedbackStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) { return const Center(child: CircularProgressIndicator()); }
          if (snapshot.hasError) { return Center(child: Text('Error: ${snapshot.error}')); }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) { return const Center(child: Text('No feedback messages yet.')); }

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final doc = snapshot.data!.docs[index];
              final feedback = FeedbackMessage.fromSnapshot(doc);

              return Card(
                margin: const EdgeInsets.only(bottom: 12.0),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text( feedback.message, style: const TextStyle(fontSize: 16, fontStyle: FontStyle.italic), ),
                      if (feedback.adminReply != null && feedback.adminReply!.isNotEmpty) Padding( padding: const EdgeInsets.only(top: 10.0, left: 10.0), child: Container( padding: const EdgeInsets.all(10.0), decoration: BoxDecoration( color: Colors.pink[50], borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.pink[100]!)), child: Column( crossAxisAlignment: CrossAxisAlignment.start, children: [ Text("Your Reply:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.pink[700])), Text(feedback.adminReply!), ],),),),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column( crossAxisAlignment: CrossAxisAlignment.start, children: [ Text( '- ${feedback.customerName}', style: const TextStyle(fontWeight: FontWeight.bold), ), Text( MaterialLocalizations.of(context).formatShortDate(feedback.date), style: TextStyle(color: Colors.grey[600], fontSize: 12), ), ], ),
                          ElevatedButton.icon(
                            icon: Icon( feedback.hasReplied ? Icons.edit_note : Icons.reply, size: 18, ),
                            label: Text(feedback.adminReply != null && feedback.adminReply!.isNotEmpty ? 'Edit Reply' : 'Reply'),
                            style: ElevatedButton.styleFrom( backgroundColor: feedback.hasReplied ? Colors.grey : Colors.blue, foregroundColor: Colors.white ),
                            onPressed: () => _showReplyDialog(feedback),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        });
  }

  // --- Reviews Tab ---
  Widget _buildReviewsTab() {
     final Stream<QuerySnapshot> productStream = FirebaseFirestore.instance .collection('products').snapshots();
     // Explicitly return the StreamBuilder
     return StreamBuilder<QuerySnapshot>(
        stream: productStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) { return const Center(child: CircularProgressIndicator()); }
          if (snapshot.hasError) { return Center(child: Text('Error: ${snapshot.error}')); }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) { return const Center(child: Text('No products found or rated yet.')); }

          List<Map<String, dynamic>> ratedProducts = [];
          for (var doc in snapshot.data!.docs) {
             try {
                final product = Product.fromSnapshot(doc);
                final data = doc.data() as Map<String, dynamic>;
                int ratingCount = data['ratingCount'] ?? 0;
                double totalScore = (data['totalRatingScore'] ?? 0.0).toDouble();
                double averageRating = (ratingCount > 0) ? (totalScore / ratingCount) : 0.0;
                ratedProducts.add({ 'product': product, 'averageRating': averageRating, 'ratingCount': ratingCount, });
             } catch (e) { print("Error processing product snapshot ${doc.id}: $e"); }
          }
          ratedProducts.sort((a, b) => b['averageRating'].compareTo(a['averageRating']));

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: ratedProducts.length,
            itemBuilder: (context, index) {
              final item = ratedProducts[index];
              final Product product = item['product'];
              final double avgRating = item['averageRating'];
              final int count = item['ratingCount'];
              bool isNetworkImage = product.imageUrl.startsWith('http');

              return Card(
                margin: const EdgeInsets.only(bottom: 12.0),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12.0),
                  leading: isNetworkImage ? Image.network(product.imageUrl, width: 60, height: 60, fit: BoxFit.cover, errorBuilder: (c,e,s)=>Container(width: 60, height: 60, color: Colors.grey[200])) : Container(width: 60, height: 60, color: Colors.blue[50], child: const Icon(Icons.checkroom, color: Colors.blueGrey)),
                  title: Text( product.name, style: const TextStyle(fontWeight: FontWeight.bold), ),
                  subtitle: Text('$count Reviews'),
                  trailing: (count > 0) ? Chip( backgroundColor: Colors.amber[100], label: Row( mainAxisSize: MainAxisSize.min, children: [ Icon(Icons.star, color: Colors.amber[800], size: 20), const SizedBox(width: 4), Text( avgRating.toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),),],),) : const Text("Not Rated", style: TextStyle(color: Colors.grey)),
                ),
              );
            },
          );
        });
  }
} // End of State class