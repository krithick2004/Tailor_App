// Paste this entire code into lib/pages/profile_page.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// Using absolute package paths for all local imports
import 'package:tailor_shop/models/user_model.dart';
import 'package:tailor_shop/pages/login_page.dart';
import 'package:tailor_shop/pages/order_history_page.dart'; // <<< Absolute import
import 'package:tailor_shop/pages/measurement_profile_page.dart';
import 'package:tailor_shop/pages/settings_page.dart';
import 'package:tailor_shop/pages/edit_profile_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    final Stream<DocumentSnapshot> userStream = user != null
      ? FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots()
      : Stream.empty(); // Use Stream.empty() for logged-out state

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // --- User Header (Uses StreamBuilder) ---
            StreamBuilder<DocumentSnapshot>(
              stream: userStream,
              builder: (context, snapshot) {
                UserModel? userModel;
                String displayName = 'N/A';
                String displayEmail = user?.email ?? 'N/A'; // Fallback to auth email

                if (snapshot.connectionState == ConnectionState.waiting) {
                   displayName = "Loading...";
                } else if (snapshot.hasError) {
                   displayName = "Error";
                   // Consider logging the error for debugging
                   // print("Error fetching user data: ${snapshot.error}");
                } else if (snapshot.hasData && snapshot.data!.exists) {
                   userModel = UserModel.fromSnapshot(snapshot.data!);
                   displayName = userModel.name;
                   displayEmail = userModel.email;
                } else if (user != null && (!snapshot.hasData || !snapshot.data!.exists)) {
                    // Handle case where user exists in Auth but not Firestore yet
                    displayName = user.displayName ?? "N/A";
                }

                // Return the header widget in all cases
                return Container(
                  padding: const EdgeInsets.all(32.0),
                  decoration: BoxDecoration( color: Colors.pink[50], ),
                  child: Column(
                    children: [
                      const SizedBox(height: 16),
                      const CircleAvatar( radius: 50, backgroundColor: Colors.pink, child: Icon(Icons.person, size: 60, color: Colors.white), ),
                      const SizedBox(height: 16),
                      Text( displayName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),),
                      Text( displayEmail, style: const TextStyle(fontSize: 16, color: Colors.black54),),
                    ],
                  ),
                );
              } // End of StreamBuilder builder
            ), // End of StreamBuilder
            const SizedBox(height: 20),

            // --- Menu Options ---
             _buildProfileOption(
              context, icon: Icons.edit, title: 'Edit Profile',
              onTap: () {
                if (user != null) { Navigator.push(context, MaterialPageRoute(builder: (context) => const EditProfilePage())); }
                else { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please log in to edit profile.'))); }
              },
            ),
            _buildProfileOption(
              context, icon: Icons.receipt_long, title: 'Order History',
              onTap: () {
                if (user != null) {Navigator.push(context, MaterialPageRoute(builder: (context) => const OrderHistoryPage()));} // <<< Correct usage
                else {ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please log in.')));}
              },
            ),
            _buildProfileOption(
              context, icon: Icons.straighten, title: 'My Measurement Profile',
              onTap: () {
                if (user != null) {Navigator.push(context, MaterialPageRoute(builder: (context) => const MeasurementProfilePage()));}
                else {ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please log in.')));}
              },
            ),
            _buildProfileOption(
              context, icon: Icons.settings, title: 'Settings',
              onTap: () { Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsPage())); },
            ),
            _buildProfileOption(
              context, icon: Icons.help_outline, title: 'Help & Support',
              onTap: () {
                 showDialog( context: context, builder: (ctx) => AlertDialog( title: const Text('Help & Support'), content: const Text('For any help, please contact us at support@tailorshop.com.'), actions: [TextButton(child: const Text('Close'), onPressed: () => Navigator.of(ctx).pop())],),);
                },
             ),

            const SizedBox(height: 40),

            // --- Logout Button ---
             Padding(
               padding: const EdgeInsets.symmetric(horizontal: 32.0),
               child: ElevatedButton(
                 style: ElevatedButton.styleFrom( backgroundColor: Colors.pink[300], foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder( borderRadius: BorderRadius.circular(30),),),
                 onPressed: () {
                   FirebaseAuth.instance.signOut();
                   // Use context cautiously after async gap or sign out
                   if(context.mounted) {
                       Navigator.pushAndRemoveUntil( context, MaterialPageRoute(builder: (context) => const LoginPage()), (Route<dynamic> route) => false, );
                   } else {
                       print("Cannot pop navigator - context is invalid after sign out");
                   }
                 },
                 child: const Text('LOGOUT', style: TextStyle(fontSize: 16)),
               ),
             ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
} // End of ProfilePage class


// --- HELPER WIDGET (Defined ONCE, outside the class) ---
Widget _buildProfileOption(BuildContext context, {required IconData icon, required String title, required VoidCallback onTap}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
      child: Card(
        elevation: 2,
        child: ListTile(
          leading: Icon(icon, color: Colors.pink),
          title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
          trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          onTap: onTap,
        ),
      ),
    );
  }
// --------------------------------------------------------------------