// Paste this code into lib/pages/edit_profile_page.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Keep for PlatformException if needed later
import '../models/user_model.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = true; // Start as true
  bool _isSaving = false;
  // Removed _isFetchingLocation as location feature was removed

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  String _email = '';

  // Removed Location object

  @override
  void initState() {
    super.initState();
    // Use WidgetsBinding to ensure context is available after build
    WidgetsBinding.instance.addPostFrameCallback((_) {
       _loadUserData();
    });
  }

  DocumentReference? get _userDocRef {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      print("EditProfilePage: User is null, cannot get doc ref."); // Debug print
      return null;
    }
    return FirebaseFirestore.instance.collection('users').doc(user.uid);
  }

  // --- UPDATED Load Function ---
  Future<void> _loadUserData() async {
    // Ensure loading is true at the start if not already set
    if (!_isLoading && mounted) {
       setState(() => _isLoading = true );
    }

    final docRef = _userDocRef; // Capture ref
    print("EditProfilePage: Loading data for docRef: ${docRef?.path}"); // Debug print

    if (docRef == null) {
      print("EditProfilePage: docRef is null, stopping load."); // Debug print
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      final doc = await docRef.get();
      print("EditProfilePage: Document snapshot received. Exists: ${doc.exists}"); // Debug print

      // Check mounted *before* using context or setState
      if (mounted) {
        if (doc.exists) {
          final userModel = UserModel.fromSnapshot(doc);
          print("EditProfilePage: Data found: ${userModel.name}"); // Debug print
          setState(() {
            _nameController.text = userModel.name;
            _phoneController.text = userModel.phone;
            _addressController.text = userModel.address;
            _email = userModel.email;
            // _isLoading = false; // Set loading false inside setState
          });
        } else {
           print("EditProfilePage: Document does not exist."); // Debug print
           // If doc doesn't exist, still load email from Auth as fallback
           final currentUser = FirebaseAuth.instance.currentUser;
           if(currentUser != null) {
              setState(() {
                 _email = currentUser.email ?? 'N/A';
              });
           }
        }
      }
    } catch (e) {
      print("Error loading user data: $e"); // Debug print
       if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(backgroundColor: Colors.red, content: Text('Could not load profile data.')));
       }
    } finally {
       // Ensure isLoading is set to false regardless of outcome
       if (mounted) {
          print("EditProfilePage: Setting isLoading to false in finally block."); // Debug print
          setState(() { _isLoading = false; });
       }
    }
  }

  // --- Save Function (Unchanged from previous fix) ---
  Future<void> _saveProfile() async {
    final docRef = _userDocRef;
    if (!_formKey.currentState!.validate()) return;
    if (docRef == null) return;
    setState(() => _isSaving = true);
    try {
      final Map<String, dynamic> dataToUpdate = {
        'name': _nameController.text.trim(), 'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(), 'email': _email, 'uid': docRef.id,
      };
      await docRef.set(dataToUpdate, SetOptions(merge: true));
      if (mounted) { ScaffoldMessenger.of(context).showSnackBar( const SnackBar(backgroundColor: Colors.green, content: Text('Profile updated successfully!')),); Navigator.pop(context); }
    } catch (e) { if (mounted) { ScaffoldMessenger.of(context).showSnackBar( SnackBar(backgroundColor: Colors.red, content: Text('Failed to update profile: $e')),); }
    } finally { if (mounted) { setState(() => _isSaving = false); } }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        actions: [
          if (_isSaving) const Padding( padding: EdgeInsets.all(16.0), child: CircularProgressIndicator(color: Colors.white), )
          else IconButton(icon: const Icon(Icons.save), onPressed: _saveProfile)
        ],
      ),
      // --- Check isLoading state ---
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                     Padding(
                       padding: const EdgeInsets.only(bottom: 16.0),
                       child: InputDecorator(
                         decoration: const InputDecoration( labelText: 'Email (Cannot be changed here)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.email), ),
                         // Show loading text if email is still empty AND loading isn't finished yet
                         child: Text(_email.isNotEmpty ? _email : (_isLoading ? 'Loading...' : 'N/A'), style: const TextStyle(fontSize: 16)),
                       ),
                     ),
                    TextFormField( controller: _nameController, decoration: const InputDecoration(labelText: 'Full Name', border: OutlineInputBorder(), prefixIcon: Icon(Icons.person)), validator: (value) => (value == null || value.isEmpty) ? 'Please enter your name' : null,),
                    const SizedBox(height: 16),
                    TextFormField( controller: _phoneController, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone Number', border: OutlineInputBorder(), prefixIcon: Icon(Icons.phone)), validator: (value) => (value == null || value.isEmpty) ? 'Please enter your phone number' : null,),
                    const SizedBox(height: 16),
                    TextFormField( controller: _addressController, decoration: const InputDecoration(labelText: 'Address', border: OutlineInputBorder(), prefixIcon: Icon(Icons.home)), maxLines: 3,), // Removed location button
                    const SizedBox(height: 32),
                    _isSaving ? const Center(child: CircularProgressIndicator()) : ElevatedButton( style: ElevatedButton.styleFrom( padding: const EdgeInsets.symmetric(vertical: 16), textStyle: const TextStyle(fontSize: 18),), onPressed: _saveProfile, child: const Text('Save Changes'),),
                  ],
                ),
              ),
            ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }
}