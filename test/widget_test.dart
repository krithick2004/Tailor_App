// Replace the code in lib/test/widget_test.dart with this

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

// --- THIS IS THE FIX ---
// Using absolute package imports
import 'package:tailor_shop/models/cart_model.dart';
import 'package:tailor_shop/main.dart';
import 'package:tailor_shop/pages/login_page.dart'; 

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // We must wrap it in the same Provider from main.dart
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (context) => CartModel(),
        child: const TailorShopApp(),
      ),
    );

    // Verify that our app starts on the LoginPage.
    expect(find.byType(LoginPage), findsOneWidget);

    // Verify it finds the login button.
    expect(find.text('LOGIN'), findsOneWidget);
  });
}