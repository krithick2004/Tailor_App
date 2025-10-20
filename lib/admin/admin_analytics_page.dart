// Paste this code into lib/admin/admin_analytics_page.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // For date formatting

class AdminAnalyticsPage extends StatefulWidget {
  const AdminAnalyticsPage({super.key});

  @override
  State<AdminAnalyticsPage> createState() => _AdminAnalyticsPageState();
}

class _AdminAnalyticsPageState extends State<AdminAnalyticsPage> {
  // State for the dropdown - use DateTime for easier calculations
  DateTime _selectedMonthDate = DateTime(DateTime.now().year, DateTime.now().month, 1);
  final List<DateTime> _availableMonths = _generateLastMonths(6); // Generate last 6 months

  // --- Helper: Generate list of months for dropdown ---
  static List<DateTime> _generateLastMonths(int count) {
    List<DateTime> months = [];
    DateTime now = DateTime.now();
    for (int i = 0; i < count; i++) {
      months.add(DateTime(now.year, now.month - i, 1));
    }
    return months;
  }

  // --- Helper: Get Collection Count (Total) ---
  Future<int> _getCollectionCount(String collectionName) async {
    try {
      AggregateQuerySnapshot countSnapshot = await FirebaseFirestore.instance
          .collection(collectionName)
          .count()
          .get();
      return countSnapshot.count ?? 0;
    } catch (e) {
      print("Error getting total count for $collectionName: $e");
      return 0;
    }
  }

  // --- Helper - Get Collection Count for a Specific Month ---
  Future<int> _getMonthlyCollectionCount(String collectionName, DateTime month) async {
    Timestamp startOfMonth = Timestamp.fromDate(month);
    Timestamp endOfMonth = Timestamp.fromDate(DateTime(month.year, month.month + 1, 1).subtract(const Duration(milliseconds: 1)));
    String dateField = (collectionName == 'orders') ? 'orderDate' : 'date';

    try {
       AggregateQuerySnapshot countSnapshot = await FirebaseFirestore.instance
          .collection(collectionName)
          .where(dateField, isGreaterThanOrEqualTo: startOfMonth)
          .where(dateField, isLessThanOrEqualTo: endOfMonth)
          .count()
          .get();
        return countSnapshot.count ?? 0;
    } catch (e) {
      print("Error getting monthly count for $collectionName: $e");
      return 0;
    }
  }

  // --- Helper - Calculate Total Revenue ---
  Future<double> _getTotalRevenue() async {
    double totalRevenue = 0;
    try {
      QuerySnapshot querySnapshot = await FirebaseFirestore.instance
          .collection('orders')
          .where('status', isEqualTo: 'delivered') // Use lowercase
          .get();
      for (var doc in querySnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        totalRevenue += (data['totalPrice'] ?? 0.0).toDouble();
      }
      return totalRevenue;
    } catch (e) {
      print("Error calculating total revenue: $e");
      return 0.0;
    }
  }

  // --- CORRECTED Monthly Revenue Calculation ---
  Future<double> _getMonthlyRevenue(DateTime month) async {
     Timestamp startOfMonth = Timestamp.fromDate(month);
     Timestamp endOfMonth = Timestamp.fromDate(DateTime(month.year, month.month + 1, 1).subtract(const Duration(milliseconds: 1)));
     double monthlyRevenue = 0;
     try {
       QuerySnapshot querySnapshot = await FirebaseFirestore.instance
           .collection('orders')
           // Use lowercase 'delivered'
           .where('status', isEqualTo: 'delivered') // <<< CORRECTED HERE
           .where('orderDate', isGreaterThanOrEqualTo: startOfMonth)
           .where('orderDate', isLessThanOrEqualTo: endOfMonth)
           .get();
       for (var doc in querySnapshot.docs) {
         final data = doc.data() as Map<String, dynamic>;
         monthlyRevenue += (data['totalPrice'] ?? 0.0).toDouble();
       }
       return monthlyRevenue;
     } catch (e) {
       print("Error calculating monthly revenue: $e");
       return 0.0;
     }
  }


  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(
            labelColor: Colors.pink, unselectedLabelColor: Colors.grey, indicatorColor: Colors.pink,
            tabs: [ Tab(text: 'Monthly Report'), Tab(text: 'Total Analysis'), ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildMonthlyReportTab(),
                _buildTotalAnalysisTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- 1. The "Monthly Report" Tab (Uses Live Data for Counts/Revenue) ---
  Widget _buildMonthlyReportTab() {
    Key monthlyKey = ValueKey<DateTime>(_selectedMonthDate);

    return SingleChildScrollView(
      key: monthlyKey,
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Month Selector Dropdown
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: DropdownButton<DateTime>(
                value: _selectedMonthDate,
                isExpanded: true, underline: const SizedBox.shrink(),
                items: _availableMonths.map((DateTime monthDate) {
                  return DropdownMenuItem<DateTime>(
                    value: monthDate,
                    child: Text(DateFormat('MMMM yyyy').format(monthDate)),
                  );
                }).toList(),
                onChanged: (newValue) {
                  setState(() {
                    _selectedMonthDate = newValue!;
                  });
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Monthly Metrics Grid (Uses FutureBuilders)
          GridView.count(
             crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
             crossAxisSpacing: 16.0, mainAxisSpacing: 16.0, childAspectRatio: 1.5,
             children: [
               _buildRevenueCard(future: _getMonthlyRevenue(_selectedMonthDate), title: 'Monthly Revenue'),
               _buildCountCard(future: _getMonthlyCollectionCount('orders', _selectedMonthDate), title: 'Monthly Orders', icon: Icons.receipt_long, color: Colors.blue),
               _buildCountCard(future: _getMonthlyCollectionCount('appointments', _selectedMonthDate), title: 'Monthly Appointments', icon: Icons.calendar_month, color: Colors.pink),
             ],
          ),
          const SizedBox(height: 24),
          const Text('Daily Sales (This Month)', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          // Dummy Bar Chart (remains placeholder)
          Card( elevation: 3, child: Container( height: 300, padding: const EdgeInsets.all(16.0), child: BarChart( BarChartData( alignment: BarChartAlignment.spaceAround, barGroups: [ _buildBarGroup(1, 50), _buildBarGroup(2, 80), _buildBarGroup(3, 40), _buildBarGroup(4, 120), _buildBarGroup(5, 90), _buildBarGroup(6, 150), _buildBarGroup(7, 110), ], titlesData: FlTitlesData( show: true, topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)), rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)), bottomTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),), borderData: FlBorderData(show: false),),),),),
        ],
      ),
    );
  }

  // --- 2. The "Total Analysis" Tab (Uses Live Data for Counts/Revenue) ---
  Widget _buildTotalAnalysisTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GridView.count(
            crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 16.0, mainAxisSpacing: 16.0, childAspectRatio: 1.2,
            children: [
              _buildRevenueCard(future: _getTotalRevenue(), title: 'Total Revenue'),
              _buildCountCard(future: _getCollectionCount('orders'), title: 'Total Orders', icon: Icons.receipt_long, color: Colors.blue),
              _buildCountCard(future: _getCollectionCount('appointments'), title: 'Total Appointments', icon: Icons.calendar_month, color: Colors.pink),
              _buildCountCard(future: _getCollectionCount('users'), title: 'Total Customers', icon: Icons.person, color: Colors.orange), // Assumes 'users' collection
            ],
          ),
          const SizedBox(height: 24),
          const Text('Sales by Category (All Time)', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          // Dummy Pie Chart (remains placeholder)
          Card( elevation: 3, child: Container( height: 300, padding: const EdgeInsets.all(16.0), child: PieChart( PieChartData( sections: [ _buildPieSection('Kurtis', 40, Colors.pink), _buildPieSection('Sarees', 25, Colors.blue), _buildPieSection('Lehengas', 20, Colors.orange), _buildPieSection('Sherwanis', 15, Colors.green),], sectionsSpace: 4, centerSpaceRadius: 60,),),),),
        ],
      ),
    );
  }

  // --- Helper Widget for Count Cards (Uses FutureBuilder) ---
  Widget _buildCountCard({ required Future<int> future, required String title, required IconData icon, required Color color, }) {
    return FutureBuilder<int>(
      future: future,
      builder: (context, snapshot) {
        String value = '...';
        if (snapshot.connectionState == ConnectionState.done) {
          if (snapshot.hasData) { value = snapshot.data!.toString(); }
          else if (snapshot.hasError) { value = 'Error'; }
        }
        // Use the top-level helper function
        return _buildMetricCard(title: title, value: value, icon: icon, color: color);
      },
    );
  }

  // --- Helper Widget for Revenue Cards ---
   Widget _buildRevenueCard({ required Future<double> future, required String title }) {
    return FutureBuilder<double>(
      future: future,
      builder: (context, snapshot) {
        String value = '...';
        if (snapshot.connectionState == ConnectionState.done) {
          if (snapshot.hasData) { value = '₹${snapshot.data!.toStringAsFixed(2)}'; }
          else if (snapshot.hasError) { value = 'Error'; }
        }
        // Use the top-level helper function
        return _buildMetricCard(title: title, value: value, icon: Icons.currency_rupee, color: Colors.green);
      },
    );
  }

} // End of _AdminAnalyticsPageState


// --- HELPER WIDGETS (Defined ONCE, outside the State class) ---

// Helper for metric cards
Widget _buildMetricCard({ required String title, required String value, required IconData icon, required Color color, }) {
    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text( value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis,),
            Text( title, style: const TextStyle(fontSize: 16, color: Colors.black54),),
          ],
        ),
      ),
    );
  }

// Helper for bar chart
BarChartGroupData _buildBarGroup(int x, double y) {
    return BarChartGroupData( x: x, barRods: [ BarChartRodData( toY: y, color: Colors.pink, width: 20, borderRadius: const BorderRadius.only( topLeft: Radius.circular(6), topRight: Radius.circular(6), ), ), ], );
  }

// Helper for pie chart
PieChartSectionData _buildPieSection(String title, double value, Color color) {
    return PieChartSectionData( color: color, value: value, title: '${value.toInt()}%', radius: 80, titleStyle: const TextStyle( fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white,),);
}