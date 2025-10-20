// Paste this code into lib/pages/register_page.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart'; // Ensure Material Design widgets are imported
import 'package:firebase_auth/firebase_auth.dart';
import 'main_screen.dart'; // Assuming main_screen.dart is in lib/pages/

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  // Controllers for Name, Phone, Email, Passwords
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  bool _isLoading = false;
  final _formKey = GlobalKey<FormState>(); // Add form key for validation

  Future<void> _register() async {
    // Validate the form first
    if (!_formKey.currentState!.validate()) {
      return; // If form is not valid, do nothing
    }
    // Password match check (already implicitly handled by validator, but good practice)
    if (_passwordController.text != _confirmPasswordController.text) {
       if (!mounted) return;
       ScaffoldMessenger.of(context).showSnackBar( const SnackBar(backgroundColor: Colors.red, content: Text("Passwords do not match!")),);
       return;
    }

    setState(() { _isLoading = true; });

    try {
      // Create user in Firebase Auth
      UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      User? newUser = userCredential.user;

      if (newUser != null) {
        // Save user details to Firestore 'users' collection
        await FirebaseFirestore.instance.collection('users').doc(newUser.uid).set({
          'name': _nameController.text.trim(),
          'phone': _phoneController.text.trim(),
          'email': newUser.email,
          'uid': newUser.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });

        // Navigate to main app
        if (mounted) {
           Navigator.pushAndRemoveUntil( context, MaterialPageRoute(builder: (context) => const MainScreen()), (route) => false,);
        }
      }

    } on FirebaseAuthException catch (e) {
      if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar( SnackBar(backgroundColor: Colors.red, content: Text(e.message ?? "Registration failed")),);
      }
    } catch (e) {
       if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar( SnackBar(backgroundColor: Colors.red, content: Text("An error occurred: $e")),);
       }
    }
    finally {
      if (mounted) {
         setState(() { _isLoading = false; });
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Use AppBar for back navigation
      appBar: AppBar(
        backgroundColor: Colors.transparent, // Make AppBar transparent
        elevation: 0, // No shadow
        leading: IconButton( // Add back button
             icon: Icon(Icons.arrow_back, color: Colors.grey[700]),
             onPressed: () => Navigator.of(context).pop(),
         ),
      ),
      extendBodyBehindAppBar: true, // Allow body to go behind AppBar
      body: Container(
        decoration: BoxDecoration( gradient: LinearGradient( begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.pink[50]!, Colors.blue[100]!],),),
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32.0),
              // Use Form widget
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Create Account", style: TextStyle(fontSize: 26, fontWeight: FontWeight.w300, color: Colors.black87)),
                    const Text("Start your journey", style: TextStyle(fontSize: 16, color: Colors.black54)),
                    const SizedBox(height: 40),

                    // Use TextFormField for validation
                    _buildTextFormField(Icons.person_outline, "Full Name", controller: _nameController),
                    const SizedBox(height: 16),
                    _buildTextFormField(Icons.phone_outlined, "Phone Number", controller: _phoneController, keyboardType: TextInputType.phone),
                    const SizedBox(height: 16),
                    _buildTextFormField(Icons.email_outlined, "Email", controller: _emailController, keyboardType: TextInputType.emailAddress),
                    const SizedBox(height: 16),
                    _buildTextFormField(Icons.lock_outline, "Password", isPassword: true, controller: _passwordController),
                    const SizedBox(height: 16),
                    _buildTextFormField(Icons.lock_outline, "Confirm Password", isPassword: true, controller: _confirmPasswordController,
                      // Add validator for confirm password
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'Please confirm your password';
                        if (value != _passwordController.text) return 'Passwords do not match';
                        return null;
                      },
                    ),
                    const SizedBox(height: 40),

                    _isLoading ? const CircularProgressIndicator() : ElevatedButton( style: ElevatedButton.styleFrom( backgroundColor: Colors.pink[300], foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 80, vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),), onPressed: _register, child: const Text("REGISTER", style: TextStyle(fontSize: 16)),),
                    const SizedBox(height: 20),
                    Row( mainAxisAlignment: MainAxisAlignment.center, children: [ const Text("Already have an account?", style: TextStyle(color: Colors.black54)), TextButton( onPressed: () => Navigator.pop(context), child: Text("Login", style: TextStyle(color: Colors.pink[400], fontWeight: FontWeight.bold)),),],),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Changed to TextFormField
  Widget _buildTextFormField(IconData icon, String hintText, {bool isPassword = false, TextEditingController? controller, TextInputType? keyboardType, String? Function(String?)? validator}) {
    return TextFormField( // Changed to TextFormField
      controller: controller,
      obscureText: isPassword,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hintText, prefixIcon: Icon(icon, color: Colors.black45),
        filled: true, fillColor: Colors.white.withOpacity(0.7),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
        errorStyle: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold), // Style validation errors
      ),
      // Add default validator and allow override
      validator: validator ?? (value) {
          if (value == null || value.isEmpty) {
            return 'Please enter $hintText';
          }
          if (hintText == "Email" && !RegExp(r'\S+@\S+\.\S+').hasMatch(value)) {
             return 'Please enter a valid email address';
          }
          if (hintText == "Password" && value.length < 6) {
             return 'Password must be at least 6 characters';
          }
          return null; // Return null if valid
        },
    );
  }
}