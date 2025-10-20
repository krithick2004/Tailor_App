// Paste this code into lib/pages/notification_settings_page.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Correct Import
import 'package:flutter/material.dart';

class NotificationSettingsPage extends StatefulWidget {
  const NotificationSettingsPage({super.key});

  @override
  State<NotificationSettingsPage> createState() => _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<NotificationSettingsPage> {
  bool _isLoading = true;

  // State variables for the toggles
  bool _appointmentReminders = true;
  bool _orderUpdates = true;
  bool _promotionalOffers = false;

  // Reference to the user's settings document
  DocumentReference? get _settingsDocRef {
    // FirebaseAuth should be recognized now
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return FirebaseFirestore.instance.collection('user_settings').doc(user.uid);
  }

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  // Load existing settings from Firestore
  Future<void> _loadSettings() async {
    if (_settingsDocRef == null) {
      if (mounted) setState(() { _isLoading = false; }); // Check mounted
      return;
    }
    try {
      final doc = await _settingsDocRef!.get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        // Use mounted check before setState in async gap
        if (mounted) {
          setState(() {
            _appointmentReminders = data['appointmentReminders'] ?? true;
            _orderUpdates = data['orderUpdates'] ?? true;
            _promotionalOffers = data['promotionalOffers'] ?? false;
          });
        }
      }
    } catch (e) {
      print("Error loading settings: $e");
    } finally {
       if (mounted) {
         setState(() { _isLoading = false; });
       }
    }
  }

  // Update a specific setting in Firestore
  Future<void> _updateSetting(String key, bool value) async {
    if (_settingsDocRef == null) return;
    try {
      await _settingsDocRef!.set({key: value}, SetOptions(merge: true));
    } catch (e) {
      print("Error updating setting: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(backgroundColor: Colors.red, content: Text('Failed to save setting.')),
        );
      }
      // Optional: revert state if save failed
      // setState(() { /* revert the toggle value */ });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Settings'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                SwitchListTile(
                  title: const Text('Appointment Reminders'),
                  subtitle: const Text('Get notified about upcoming appointments'),
                  value: _appointmentReminders,
                  onChanged: (bool value) {
                    setState(() { _appointmentReminders = value; });
                    _updateSetting('appointmentReminders', value);
                  },
                  secondary: const Icon(Icons.calendar_today),
                ),
                SwitchListTile(
                  title: const Text('Order Updates'),
                  subtitle: const Text('Track your order status'),
                  value: _orderUpdates,
                  onChanged: (bool value) {
                    setState(() { _orderUpdates = value; });
                    _updateSetting('orderUpdates', value);
                  },
                  secondary: const Icon(Icons.local_shipping),
                ),
                SwitchListTile(
                  title: const Text('Promotional Offers'),
                  subtitle: const Text('Receive info about sales'),
                  value: _promotionalOffers,
                  onChanged: (bool value) {
                    setState(() { _promotionalOffers = value; });
                    _updateSetting('promotionalOffers', value);
                  },
                  secondary: const Icon(Icons.campaign),
                ),
              ],
            ),
    );
  }
}