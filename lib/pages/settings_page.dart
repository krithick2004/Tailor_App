// Replace the code in lib/pages/settings_page.dart with this

import 'package:firebase_auth/firebase_auth.dart'; // Import Auth
import 'package:flutter/material.dart';
import 'notification_settings_page.dart'; // Import new page
import 'language_settings_page.dart'; // Import new page

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  // --- NEW: Function to send password reset email ---
  Future<void> _sendPasswordResetEmail(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.email != null) {
      try {
        await FirebaseAuth.instance.sendPasswordResetEmail(email: user.email!);
        if (context.mounted) { // Check if widget is still mounted
           ScaffoldMessenger.of(context).showSnackBar(
             SnackBar(
               backgroundColor: Colors.green,
               content: Text('Password reset email sent to ${user.email}'),
             ),
           );
        }
      } on FirebaseAuthException catch (e) {
         if (context.mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
             SnackBar(
               backgroundColor: Colors.red,
               content: Text('Error sending reset email: ${e.message}'),
             ),
           );
         }
      } catch (e) {
         if (context.mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
             SnackBar(
               backgroundColor: Colors.red,
               content: Text('An unexpected error occurred: $e'),
             ),
           );
         }
      }
    } else {
       if (context.mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
           const SnackBar(
             backgroundColor: Colors.red,
             content: Text('Could not send reset email. User email not found.'),
           ),
         );
       }
    }
  }

  // --- NEW: Function to show About Us dialog ---
  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('About Tailor Shop App'),
        content: const Text(
          'Version 1.0.0\n\nYour premier destination for custom tailoring and boutique fashion.\n\nDeveloped with Flutter & Firebase.',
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


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        children: [
          // --- Notifications ---
          ListTile(
            leading: const Icon(Icons.notifications),
            title: const Text('Notifications'),
            subtitle: const Text('Manage push notifications'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationSettingsPage()));
            },
          ),
          // --- Change Password ---
          ListTile(
            leading: const Icon(Icons.lock),
            title: const Text('Change Password'),
            subtitle: const Text('Send password reset email'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              _sendPasswordResetEmail(context); // Call the function
            },
          ),
          // --- Language ---
          ListTile(
            leading: const Icon(Icons.language),
            title: const Text('Language'),
            subtitle: const Text('English'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
             onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const LanguageSettingsPage()));
            },
          ),
          // --- About Us ---
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About Us'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              _showAboutDialog(context); // Call the function
            },
          ),
        ],
      ),
    );
  }
}