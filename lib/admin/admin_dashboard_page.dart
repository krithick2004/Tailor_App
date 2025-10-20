// Replace the code in lib/admin/admin_dashboard_page.dart with this

import 'package:flutter/material.dart';
import 'package:tailor_shop/pages/login_page.dart';

// Import all our admin pages
import 'admin_analytics_page.dart'; // <-- 1. IMPORT the new page
import 'admin_appointments_tab.dart'; 
import 'admin_products_tab.dart';
import 'admin_bookings_calendar_page.dart'; 
import 'admin_customers_page.dart';
import 'admin_feedback_page.dart';
import 'admin_orders_page.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  int _selectedIndex = 0;
  String _currentPageTitle = 'Analytics'; 

  // 2. UPDATE the list of pages
  static final List<Widget> _adminPages = <Widget>[
    const AdminAnalyticsPage(), // <-- Use the new page here
    const AdminProductsTab(),
    const AdminOrdersPage(),
    const AdminBookingsCalendarPage(),
    const AdminCustomersPage(),
    const AdminFeedbackPage(),
    const AdminAppointmentsTab(), 
  ];

  void _onSelectItem(int index, String title) {
    setState(() {
      _selectedIndex = index;
      _currentPageTitle = title;
    });
    Navigator.of(context).pop(); // Close the drawer
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_currentPageTitle), 
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const LoginPage()),
                (Route<dynamic> route) => false,
              );
            },
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Colors.pink),
              child: Text(
                'Admin Menu',
                style: TextStyle(color: Colors.white, fontSize: 24),
              ),
            ),
            _buildDrawerItem(context, 0, 'Analytics', Icons.analytics),
            _buildDrawerItem(context, 1, 'Products', Icons.checkroom),
            _buildDrawerItem(context, 2, 'Orders Placed', Icons.receipt_long),
            _buildDrawerItem(context, 3, 'Bookings Management', Icons.calendar_month),
            _buildDrawerItem(context, 4, 'Customer Details', Icons.people),
            _buildDrawerItem(context, 5, 'Feedback & Reviews', Icons.reviews),
            const Divider(),
            _buildDrawerItem(context, 6, 'Appointment List (Old)', Icons.list_alt),
          ],
        ),
      ),
      body: _adminPages[_selectedIndex],
    );
  }

  Widget _buildDrawerItem(BuildContext context, int index, String title, IconData icon) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      selected: _selectedIndex == index,
      selectedTileColor: Colors.pink.withOpacity(0.1),
      onTap: () => _onSelectItem(index, title),
    );
  }
}