// Paste this code into lib/pages/login_page.dart

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'register_page.dart'; // Correct import for navigation
import 'main_screen.dart';   // Correct import for navigation
import '../admin/admin_dashboard_page.dart'; // Correct import for navigation

enum UserType { customer, admin }

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with SingleTickerProviderStateMixin {
  UserType _selectedUserType = UserType.customer;
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  final _formKey = GlobalKey<FormState>(); // Add form key

  Future<void> _login() async {
    // Validate form
    if (!_formKey.currentState!.validate()) {
       return;
    }

    setState(() { _isLoading = true; });

    try {
      UserCredential userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      if (userCredential.user != null) {
        // Navigate based on selected user type
        if (!mounted) return; // Check mounted before navigation
        if (_selectedUserType == UserType.admin) {
          // TODO: Add real admin check using Firestore roles or custom claims
          Navigator.pushReplacement( context, MaterialPageRoute(builder: (context) => const AdminDashboardPage()),);
        } else {
          Navigator.pushReplacement( context, MaterialPageRoute(builder: (context) => const MainScreen()),);
        }
      }

    } on FirebaseAuthException catch (e) {
      if (!mounted) return; // Check mounted
      ScaffoldMessenger.of(context).showSnackBar( SnackBar(backgroundColor: Colors.red, content: Text(e.message ?? "Login failed")),);
    } catch (e) { // Catch other potential errors
       if (!mounted) return;
       ScaffoldMessenger.of(context).showSnackBar( SnackBar(backgroundColor: Colors.red, content: Text("An unexpected error occurred: $e")),);
    }
    finally {
      if (mounted) { // Check mounted
         setState(() { _isLoading = false; });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                    FadeTransition(opacity: _fadeAnimation, child: const Icon(Icons.cut, size: 80, color: Colors.black54)),
                    const SizedBox(height: 16),
                    FadeTransition(opacity: _fadeAnimation, child: const Text("Welcome to Your Boutique", style: TextStyle(fontSize: 26, fontWeight: FontWeight.w300, color: Colors.black87))),
                    const SizedBox(height: 40),
                    _buildUserTypeToggle(),
                    const SizedBox(height: 30),
                    SlideTransition(
                      position: _slideAnimation,
                      child: FadeTransition(
                        opacity: _fadeAnimation,
                        child: Column(
                          children: [
                            // Use TextFormField
                            _buildTextFormField(Icons.email_outlined, "Email", controller: _emailController, keyboardType: TextInputType.emailAddress),
                            const SizedBox(height: 16),
                            _buildTextFormField(Icons.lock_outline, "Password", isPassword: true, controller: _passwordController),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                    SlideTransition(
                      position: _slideAnimation,
                      child: FadeTransition(
                        opacity: _fadeAnimation,
                        child: _isLoading ? const CircularProgressIndicator() : ElevatedButton( style: ElevatedButton.styleFrom( backgroundColor: Colors.pink[300], foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 80, vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),), onPressed: _login, child: const Text("LOGIN", style: TextStyle(fontSize: 16)),),
                      ),
                    ),
                    const SizedBox(height: 20),
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: Row( mainAxisAlignment: MainAxisAlignment.center, children: [ const Text("Don't have an account?", style: TextStyle(color: Colors.black54)), TextButton( onPressed: () { Navigator.push(context, MaterialPageRoute(builder: (context) => const RegisterPage())); }, child: Text("Register", style: TextStyle(color: Colors.pink[400], fontWeight: FontWeight.bold)),),],),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUserTypeToggle() {
    return Container( decoration: BoxDecoration(color: Colors.white.withOpacity(0.5), borderRadius: BorderRadius.circular(30)), child: Row( mainAxisSize: MainAxisSize.min, children: [ _buildToggleButton(UserType.customer, "Customer"), _buildToggleButton(UserType.admin, "Admin"),],),);
  }

  Widget _buildToggleButton(UserType userType, String text) {
    final isSelected = _selectedUserType == userType;
    return GestureDetector(
      onTap: () { setState(() { _selectedUserType = userType; }); },
      child: AnimatedContainer( duration: const Duration(milliseconds: 300), padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12), decoration: BoxDecoration( color: isSelected ? Colors.pink[300] : Colors.transparent, borderRadius: BorderRadius.circular(30),), child: Text(text, style: TextStyle(color: isSelected ? Colors.white : Colors.black54, fontWeight: FontWeight.bold)),),
    );
  }

  // Changed to TextFormField
  Widget _buildTextFormField(IconData icon, String hintText, {bool isPassword = false, TextEditingController? controller, TextInputType? keyboardType}) {
    return TextFormField( // Changed to TextFormField
      controller: controller,
      obscureText: isPassword,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hintText, prefixIcon: Icon(icon, color: Colors.black45),
        filled: true, fillColor: Colors.white.withOpacity(0.7),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
        errorStyle: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
      ),
      validator: (value) { // Add basic validation
          if (value == null || value.isEmpty) {
            return 'Please enter $hintText';
          }
          if (hintText == "Email" && !RegExp(r'\S+@\S+\.\S+').hasMatch(value)) {
             return 'Please enter a valid email address';
          }
          return null; // Return null if valid
        },
    );
  }
}