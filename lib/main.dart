// Replace the code in lib/main.dart with this

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';

// --- THIS IS THE FIX ---
// Using absolute package imports
import 'package:tailor_shop/models/cart_model.dart';
import 'package:tailor_shop/pages/login_page.dart';
import 'package:tailor_shop/firebase_options.dart'; 

void main() async {
  // Make sure Flutter is ready
  WidgetsFlutterBinding.ensureInitialized();
  
  // PASS THE OPTIONS to initializeApp
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Run your app
  runApp(
    ChangeNotifierProvider(
      create: (context) => CartModel(),
      child: const TailorShopApp(),
    ),
  );
}

class TailorShopApp extends StatelessWidget {
  const TailorShopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tailor Shop',
      theme: ThemeData(
        primarySwatch: Colors.pink,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        scaffoldBackgroundColor: Colors.grey[50],
      ),
      home: const LoginPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}