// Paste this code into lib/admin/admin_orders_page.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
// Ensure correct import with prefix
import '../models/order_model.dart' as app_order;

class AdminOrdersPage extends StatefulWidget {
  const AdminOrdersPage({super.key});

  @override
  State<AdminOrdersPage> createState() => _AdminOrdersPageState();
}

class _AdminOrdersPageState extends State<AdminOrdersPage> {

  @override
  Widget build(BuildContext context) {
    print("--- Building AdminOrdersPage ---"); // Log build
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(
            labelColor: Colors.pink,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.pink,
            tabs: [
              Tab(text: 'Active Orders'),
              Tab(text: 'Order History'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                // Active Orders: Query for 'pending' and 'shipped' (lowercase)
                _buildOrderListStream(['pending', 'shipped'], 'Active'), // Pass tab name for logging
                // Order History: Query for 'delivered' and 'cancelled' (lowercase)
                _buildOrderListStream(['delivered', 'cancelled'], 'History'), // Pass tab name for logging
              ],
            ),
          ),
        ],
      ),
    );
  }

  // StreamBuilder widget to display orders based on status list
  Widget _buildOrderListStream(List<String> statuses, String tabName) {
    print("--- Building $tabName StreamBuilder for statuses: $statuses ---");

    // ** DEBUGGING STEP 1: Temporarily remove status filter to fetch ALL orders **
    // Comment out the .where clause temporarily to see if *any* data is fetched
    final Stream<QuerySnapshot> orderStream = FirebaseFirestore.instance
        .collection('orders')
        // .where('status', whereIn: statuses) // <<< TEMPORARILY COMMENT THIS OUT
        .orderBy('orderDate', descending: true) // Requires index on just orderDate if where is removed
        .snapshots();
    print("Querying collection 'orders', ordering by orderDate DESC.");


    return StreamBuilder<QuerySnapshot>(
      stream: orderStream,
      builder: (context, snapshot) {
        print("--- $tabName StreamBuilder State: ${snapshot.connectionState} ---");

        if (snapshot.connectionState == ConnectionState.waiting) {
          print("$tabName: Waiting for data...");
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          print("!!! Firestore Error ($tabName): ${snapshot.error}");
           // Check specifically for index errors if the .where clause IS active
          if (snapshot.error.toString().contains('index') && statuses.isNotEmpty) {
             return Center(child: Padding(
               padding: const EdgeInsets.all(16.0),
               child: Text('Error: Firestore index required for this query (Status: ${statuses.join(', ')} & Date Desc). Please create it using the link in the debug console or Firebase console.', textAlign: TextAlign.center),
             ));
          } else if (snapshot.error.toString().contains('index')) {
             // Index error for just orderDate DESC
              return Center(child: Padding(
               padding: const EdgeInsets.all(16.0),
               child: Text('Error: Firestore index required for this query (orderDate Desc). Please create it.', textAlign: TextAlign.center),
             ));
          }
          return Center(child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text('Something went wrong. Check Firestore Rules/Index.\nError: ${snapshot.error}', textAlign: TextAlign.center),
          ));
        }

        if (!snapshot.hasData || snapshot.data == null || snapshot.data!.docs.isEmpty) {
          print("!!! No Data Found ($tabName - Statuses: $statuses). hasData: ${snapshot.hasData}, docs empty: ${snapshot.data?.docs.isEmpty}");
          return Center(
            child: Text(
              'No orders found in Firestore collection.', // Changed message temporarily
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          );
        }

        final orderDocs = snapshot.data!.docs;
        print("!!! Data Found ($tabName - Querying for: $statuses): ${orderDocs.length} TOTAL orders fetched (filter may be commented out).");
        print("First doc data (if exists): ${orderDocs.isNotEmpty ? orderDocs.first.data() : 'N/A'}"); // Log first doc data

        // ** DEBUGGING STEP 2: Filter MANUALLY after fetching **
        // This helps confirm if the fetched data includes the expected statuses
        final filteredDocs = orderDocs.where((doc) {
            try {
                final data = doc.data() as Map<String, dynamic>;
                final statusString = (data['status'] as String?)?.toLowerCase();
                print("  - Checking doc ${doc.id}, status: '$statusString'"); // Log status found
                return statuses.contains(statusString); // Check if fetched status is in the list we want
            } catch (e) {
                print("  - Error reading status for doc ${doc.id}: $e");
                return false;
            }
        }).toList();

         print("!!! After manual filter for statuses [$statuses], ${filteredDocs.length} orders remain."); // Log count after manual filter

         if (filteredDocs.isEmpty) {
            return Center(
              child: Text(
                'No orders found matching status: ${statuses.join(', ')}.', // More specific message
                style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
          );
         }


        // Build list using MANUALLY filtered docs
        return ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: filteredDocs.length, // Use filtered list count
          itemBuilder: (context, index) {
            final doc = filteredDocs[index]; // Use filtered list item
            try {
               final order = app_order.Order.fromSnapshot(doc);
               print("    - Displaying Order ${order.id.substring(0, 6)} with status: ${order.status.name}");
               return _buildOrderCard(order);
            } catch (e) {
               print("!!! Error parsing order doc ${doc.id}: $e");
               final data = doc.data() as Map<String, dynamic>?;
               return ListTile(
                 title: Text("Error displaying order ${doc.id}"),
                 subtitle: Text("Parsing Error: $e\nData: ${data?.toString() ?? 'null'}"),
                 tileColor: Colors.red[50],
               );
            }
          },
        );
      },
    );
  }

  // --- Widget Functions (Unchanged) ---
  Widget _buildOrderCard(app_order.Order order) {
    return Card(
      elevation: 3, margin: const EdgeInsets.only(bottom: 16.0),
      child: Padding( padding: const EdgeInsets.all(16.0), child: Column( crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row( mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [ Text( 'Order #${order.id.substring(0, 6)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),), Text( '₹${order.totalPrice.toStringAsFixed(2)}', style: const TextStyle( fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green),),],),
            const Divider(height: 20),
            Text( 'Customer: ${order.customerName}', style: const TextStyle(fontSize: 16),),
            Text( 'Phone: ${order.customerPhone}', style: const TextStyle(fontSize: 16, color: Colors.black54),),
            const SizedBox(height: 12),
            const Text( 'Items:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),),
            ...order.items.map((item) { if (item is Map) { return Text('- ${item['name'] ?? 'Unknown Item'}');} return const Text('- Invalid item data'); }).toList(),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Chip(
                  label: Text( order.status.name.toUpperCase(),),
                  backgroundColor: _getStatusColor(order.status),
                  labelStyle: const TextStyle(color: Colors.white),
                ),
                _buildActionButton(order),
              ],
            ),
          ],),),);
  }

  Widget _buildActionButton(app_order.Order order) {
    if (order.status == app_order.OrderStatus.pending) { return ElevatedButton( onPressed: () { FirebaseFirestore.instance.collection('orders').doc(order.id).update({'status': 'shipped'}); }, child: const Text('Mark as Shipped'),); }
    if (order.status == app_order.OrderStatus.shipped) { return ElevatedButton( onPressed: () { FirebaseFirestore.instance.collection('orders').doc(order.id).update({'status': 'delivered'}); }, child: const Text('Mark as Delivered'),); }
    return const SizedBox.shrink();
  }

  Color _getStatusColor(app_order.OrderStatus status) {
     switch (status) { case app_order.OrderStatus.pending: return Colors.orange; case app_order.OrderStatus.shipped: return Colors.blue; case app_order.OrderStatus.delivered: return Colors.green; case app_order.OrderStatus.cancelled: return Colors.red; default: return Colors.grey; }
  }
} // End of State class