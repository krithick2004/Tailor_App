// Replace the code in lib/admin/admin_customers_page.dart with this

import 'package:cloud_firestore/cloud_firestore.dart'; // Import Firestore
import 'package:flutter/material.dart';
import '../models/customer_model.dart';
import 'admin_customer_detail_page.dart';

class AdminCustomersPage extends StatefulWidget {
  const AdminCustomersPage({super.key});

  @override
  State<AdminCustomersPage> createState() => _AdminCustomersPageState();
}

class _AdminCustomersPageState extends State<AdminCustomersPage> {
  // Controller for the search bar
  final TextEditingController _searchController = TextEditingController();
  // State variable to hold the search query
  String _searchQuery = "";

  @override
  void initState() {
    super.initState();
    // Add listener to update search query state
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Stream that listens to the 'users' collection
    final Stream<QuerySnapshot> usersStream = FirebaseFirestore.instance
        .collection('users')
        .snapshots(); // Add .orderBy('name') if desired

    return Column(
      children: [
        // --- Search Bar ---
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: TextField(
            controller: _searchController, // Use the controller
            decoration: InputDecoration(
              labelText: 'Search by Name, Phone, or Email',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder( borderRadius: BorderRadius.circular(30.0),),
              filled: true, fillColor: Colors.white,
              // Add a clear button
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () { _searchController.clear(); },
                    )
                  : null,
            ),
          ),
        ),

        // --- Customer List (using StreamBuilder) ---
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: usersStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(child: Text('No customers found.'));
              }

              // Filter the results based on the search query
              final filteredDocs = snapshot.data!.docs.where((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final customer = Customer.fromSnapshot(doc); // Create model

                final nameMatches = customer.name.toLowerCase().contains(_searchQuery);
                final phoneMatches = customer.phone.contains(_searchQuery); // Phone doesn't need lowercase
                final emailMatches = customer.email.toLowerCase().contains(_searchQuery);

                return nameMatches || phoneMatches || emailMatches;
              }).toList(); // Convert the filtered results to a list

               if (filteredDocs.isEmpty) {
                  return const Center(child: Text('No customers match your search.'));
               }

              // Build the list using the filtered documents
              return ListView.builder(
                itemCount: filteredDocs.length,
                itemBuilder: (context, index) {
                  final doc = filteredDocs[index];
                  final customer = Customer.fromSnapshot(doc); // Create model

                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
                    child: ListTile(
                      leading: CircleAvatar( child: Icon(Icons.person),),
                      title: Text(customer.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(customer.email), // Show email
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        Navigator.push( context, MaterialPageRoute( builder: (context) => AdminCustomerDetailPage(customer: customer),),);
                      },
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}