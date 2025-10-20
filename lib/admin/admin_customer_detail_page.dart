// Paste this code into lib/admin/admin_customer_detail_page.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/customer_model.dart';
import 'admin_customer_notes_page.dart';

// 1. Change to StatefulWidget
class AdminCustomerDetailPage extends StatefulWidget {
  final Customer customer;
  const AdminCustomerDetailPage({super.key, required this.customer});

  @override
  State<AdminCustomerDetailPage> createState() => _AdminCustomerDetailPageState();
}

// 2. Create the State class
class _AdminCustomerDetailPageState extends State<AdminCustomerDetailPage> {

  // --- Move fetching logic into the State class ---
  Future<Map<String, dynamic>> _fetchCustomerValueData() async {
    int orderCount = 0;
    int appointmentCount = 0;
    double totalSpent = 0.0;
    String customerUid = widget.customer.uid; // Access customer via widget.customer

    try {
      // Count Orders
      AggregateQuerySnapshot orderSnap = await FirebaseFirestore.instance
          .collection('orders')
          .where('userId', isEqualTo: customerUid)
          .count()
          .get();
      orderCount = orderSnap.count ?? 0;

      // Count Appointments
      AggregateQuerySnapshot apptSnap = await FirebaseFirestore.instance
          .collection('appointments')
          .where('userId', isEqualTo: customerUid)
          .count()
          .get();
      appointmentCount = apptSnap.count ?? 0;

      // Calculate Total Spent (from Delivered Orders)
      QuerySnapshot deliveredOrdersSnap = await FirebaseFirestore.instance
          .collection('orders')
          .where('userId', isEqualTo: customerUid)
          .where('status', isEqualTo: 'Delivered')
          .get();
      for (var doc in deliveredOrdersSnap.docs) {
        final data = doc.data() as Map<String, dynamic>;
        totalSpent += (data['totalPrice'] ?? 0.0).toDouble();
      }
    } catch (e) {
      print("Error fetching customer value data: $e");
      return {'orders': 0, 'appointments': 0, 'spent': 0.0, 'error': true};
    }

    return { 'orders': orderCount, 'appointments': appointmentCount, 'spent': totalSpent, 'error': false, };
  }

  // --- Move dialog logic into the State class ---
  void _showCustomerValueDialog() { // No need to pass context, it's available in State
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Value: ${widget.customer.name}'), // Access via widget.customer
        content: FutureBuilder<Map<String, dynamic>>(
          future: _fetchCustomerValueData(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox( height: 100, child: Center(child: CircularProgressIndicator()),);
            }
            if (snapshot.hasError || (snapshot.hasData && snapshot.data!['error'] == true)) {
               return const Text('Could not load customer value data.');
            }
            if (snapshot.hasData) {
              final data = snapshot.data!;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Total Orders Placed: ${data['orders']}', style: const TextStyle(fontSize: 16)),
                  Text('Total Appointments: ${data['appointments']}', style: const TextStyle(fontSize: 16)),
                  const SizedBox(height: 16),
                  Text(
                    'Total Amount Spent: ₹${(data['spent'] as double).toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              );
            }
            return const Text('No data available.');
          },
        ),
        actions: [
          TextButton(
            child: const Text('Close'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  // --- Build method is now inside the State class ---
  @override
  Widget build(BuildContext context) {
    // Access customer via widget.customer
    Customer customer = widget.customer;

    return Scaffold(
      appBar: AppBar(
        title: Text(customer.name),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- Customer Info Card ---
             Card(
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text( customer.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),),
                    const SizedBox(height: 16),
                    Row( children: [ const Icon(Icons.phone, color: Colors.grey, size: 20), const SizedBox(width: 8), Text(customer.phone, style: const TextStyle(fontSize: 16)),],),
                    const SizedBox(height: 8),
                    Row( children: [ const Icon(Icons.email, color: Colors.grey, size: 20), const SizedBox(width: 8), Text(customer.email, style: const TextStyle(fontSize: 16)), ],),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // --- Buttons ---
            ElevatedButton.icon(
              icon: const Icon(Icons.receipt_long),
              label: const Text('View Customer Value'),
              style: ElevatedButton.styleFrom( minimumSize: const Size(double.infinity, 50), ),
              onPressed: _showCustomerValueDialog, // Call the method directly
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.note_add),
              label: const Text('Add / View Notes'),
              style: ElevatedButton.styleFrom( minimumSize: const Size(double.infinity, 50), ),
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => AdminCustomerNotesPage(customer: customer)));
              },
            ),
          ],
        ),
      ),
    );
  }
  // 3. REMOVED didChangeDependencies - not needed here
}