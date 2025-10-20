// Paste this code into lib/pages/bookings_page.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/appointment_model.dart';
// Correct import path for the History Page (assuming it's in pages)
import 'appointment_history.dart';
// Import the shared AppointmentStatusCard
import '../widgets/appointment_card.dart';

class BookingsPage extends StatefulWidget {
  const BookingsPage({super.key});

  @override
  State<BookingsPage> createState() => _BookingsPageSate();
}

class _BookingsPageSate extends State<BookingsPage> {
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  final TextEditingController _serviceController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  bool _isLoading = false;

  Future<void> _requestAppointment() async {
    final DateTime? date = _selectedDate;
    final TimeOfDay? time = _selectedTime;
    final String service = _serviceController.text.trim();
    final String phone = _phoneController.text.trim();

    if (date == null || time == null || service.isEmpty || phone.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: Colors.red, content: Text('Please fill all fields to book.')));
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: Colors.red, content: Text('You must be logged in to book.')));
      return;
    }
    setState(() { _isLoading = true; });
    try {
      final appointmentData = {
        'userId': user.uid, 'serviceName': service, 'customerPhone': phone,
        'date': Timestamp.fromDate(date), 'time': time.format(context),
        'status': AppointmentStatus.pending.name, 'proposedDate': null, 'proposedTime': null,
      };
      await FirebaseFirestore.instance.collection('appointments').add(appointmentData);
       if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: Colors.green, content: Text('Appointment Requested Successfully!')));
      _serviceController.clear(); _phoneController.clear();
      setState(() { _selectedDate = null; _selectedTime = null; });
    } catch (e) {
      print("Booking Error: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: Colors.red, content: Text('Failed to request appointment: $e')));
    } finally {
      if (mounted) { setState(() { _isLoading = false; }); }
    }
  }

   Future<void> _pickDate(BuildContext context) async {
    final DateTime? pickedDate = await showDatePicker( context: context, initialDate: DateTime.now(), firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 60)));
    if (pickedDate != null && pickedDate != _selectedDate) { setState(() { _selectedDate = pickedDate; }); }
  }
  Future<void> _pickTime(BuildContext context) async {
    final TimeOfDay? pickedTime = await showTimePicker( context: context, initialTime: TimeOfDay.now());
    if (pickedTime != null && pickedTime != _selectedTime) { setState(() { _selectedTime = pickedTime; }); }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    final Stream<QuerySnapshot> appointmentsStream = user != null
        ? FirebaseFirestore.instance .collection('appointments') .where('userId', isEqualTo: user.uid) .snapshots()
        : Stream.empty();

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // --- Booking form ---
            const Text('Book an Appointment', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Select your preferred date, time, and service.', style: TextStyle(fontSize: 16, color: Colors.grey)),
            const SizedBox(height: 32),
            TextField( controller: _serviceController, decoration: const InputDecoration(labelText: 'What do you need?', hintText: 'e.g., "Custom Blouse Stitching"', border: OutlineInputBorder(), prefixIcon: Icon(Icons.checkroom)) ),
            const SizedBox(height: 16),
            TextField( controller: _phoneController, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone Number', hintText: 'e.g., 9876543210', border: OutlineInputBorder(), prefixIcon: Icon(Icons.phone))),
            const SizedBox(height: 24),
            Card(elevation: 2, child: ListTile(leading: const Icon(Icons.calendar_today, color: Colors.pink), title: Text(_selectedDate == null ? 'Select Date' : 'Date: ${MaterialLocalizations.of(context).formatShortDate(_selectedDate!)}'), trailing: const Icon(Icons.arrow_drop_down), onTap: () => _pickDate(context))),
            const SizedBox(height: 16),
            Card(elevation: 2, child: ListTile(leading: const Icon(Icons.access_time, color: Colors.pink), title: Text(_selectedTime == null ? 'Select Time' : 'Time: ${_selectedTime!.format(context)}'), trailing: const Icon(Icons.arrow_drop_down), onTap: () => _pickTime(context))),
            const SizedBox(height: 40),
            _isLoading ? const Center(child: CircularProgressIndicator()) : ElevatedButton( style: ElevatedButton.styleFrom(backgroundColor: Colors.pink[300], foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), onPressed: _requestAppointment, child: const Text('Request Appointment')),

            // --- Appointments Section ---
            const SizedBox(height: 40),
            const Divider(thickness: 1),
            const SizedBox(height: 24),
            StreamBuilder<QuerySnapshot>( // Wrap Row in StreamBuilder
              stream: appointmentsStream,
              builder: (context, snapshot) {
                 List<Appointment> historicalAppointments = [];
                 if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                    final allUserAppointments = snapshot.data!.docs.map((doc) => Appointment.fromSnapshot(doc)).toList();
                    historicalAppointments = allUserAppointments.where((a) => a.status == AppointmentStatus.completed || a.status == AppointmentStatus.cancelled).toList();
                 }
                 return Row(
                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
                   children: [
                     const Text('My Appointments', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                     TextButton.icon(
                       icon: const Icon(Icons.history, size: 20),
                       label: const Text('History'),
                       onPressed: () {
                         if (user == null) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please log in.'))); return; }
                         Navigator.push( context, MaterialPageRoute( builder: (context) => AppointmentHistoryPage( historicalAppointments: historicalAppointments, ), ), );
                       },
                     )
                   ],
                 );
              }
            ),
            const SizedBox(height: 16),
            StreamBuilder<QuerySnapshot>(
              stream: appointmentsStream,
              builder: (context, snapshot) {
                 if (user == null) { return const Center(child: Text('Please log in to see appointments.'));}
                 if (snapshot.connectionState == ConnectionState.waiting) { return const Center(child: CircularProgressIndicator()); }
                 if (snapshot.hasError) { return Center(child: Text('Error: ${snapshot.error}')); }
                 if (!snapshot.hasData || snapshot.data!.docs.isEmpty) { return const Center(child: Padding(padding: EdgeInsets.all(20.0), child: Text('No appointments found.', style: TextStyle(fontSize: 16, color: Colors.grey)))); }

                 final allUserAppointments = snapshot.data!.docs.map((doc) => Appointment.fromSnapshot(doc)).toList();
                 final activeAppointments = allUserAppointments.where((a) => a.status == AppointmentStatus.pending || a.status == AppointmentStatus.confirmed || a.status == AppointmentStatus.pending_customer_approval).toList();

                 if (activeAppointments.isEmpty) { return const Center(child: Padding(padding: EdgeInsets.all(20.0), child: Text('No upcoming appointments.', style: TextStyle(fontSize: 16, color: Colors.grey)))); }

                 return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: activeAppointments.length,
                    itemBuilder: (context, index) {
                      final appointment = activeAppointments[index];
                      // Use the CustomerAppointmentCard defined below
                      return CustomerAppointmentCard(appointment: appointment);
                    },
                 );
              }
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _serviceController.dispose();
    _phoneController.dispose();
    super.dispose();
  }
}

// --- Customer Appointment Card (DEFINED HERE) ---
class CustomerAppointmentCard extends StatelessWidget {
  // Added required appointment parameter
  final Appointment appointment;
  const CustomerAppointmentCard({super.key, required this.appointment});

  Future<void> _updateAppointmentStatus(AppointmentStatus newStatus) async {
    try {
      await FirebaseFirestore.instance.collection('appointments').doc(appointment.id).update({'status': newStatus.name});
      print('Appointment ${appointment.id} updated to ${newStatus.name}');
    } catch (e) {
      print('Error updating appointment ${appointment.id}: $e');
      // Optionally show SnackBar feedback
    }
  }

  // Added the build method implementation
  @override
  Widget build(BuildContext context) {
    String proposedTimeText = '';
    if (appointment.proposedDate != null && appointment.proposedTime != null) {
      final formattedDate = MaterialLocalizations.of(context).formatShortDate(appointment.proposedDate!);
      proposedTimeText = '\nAdmin proposed: $formattedDate at ${appointment.proposedTime}';
    }
    return Column(
      children: [
        // Use the shared AppointmentStatusCard from widgets folder
        AppointmentStatusCard(appointment: appointment),

        // Show buttons only if admin proposed a new time
        if (appointment.status == AppointmentStatus.pending_customer_approval)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            margin: const EdgeInsets.only(bottom: 16), // Match card margin
            decoration: BoxDecoration(
              color: Colors.blue[50],
              border: Border.all(color: Colors.blue[200]!),
              borderRadius: BorderRadius.circular(8)
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                 Text(
                   'Admin proposed a new time for this appointment:$proposedTimeText',
                   style: TextStyle(color: Colors.blue[800], fontStyle: FontStyle.italic),
                 ),
                 const SizedBox(height: 8),
                 Row(
                   mainAxisAlignment: MainAxisAlignment.end,
                   children: [
                     ElevatedButton(
                       style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, minimumSize: const Size(80, 36)),
                       onPressed: () { _updateAppointmentStatus(AppointmentStatus.confirmed); },
                       child: const Text('Accept'),
                     ),
                     const SizedBox(width: 8),
                     ElevatedButton(
                       style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, minimumSize: const Size(80, 36)),
                       onPressed: () { _updateAppointmentStatus(AppointmentStatus.cancelled); },
                       child: const Text('Reject'),
                     ),
                   ],
                 ),
              ],
            ),
          )
      ],
    );
  }
}