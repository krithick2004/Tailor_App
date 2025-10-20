// Paste this entire code into lib/pages/appointment_history.dart

import 'package:flutter/material.dart';
import '../../models/appointment_model.dart';
import '../../widgets/appointment_card.dart'; // <-- IMPORT the new shared widget

class AppointmentHistoryPage extends StatelessWidget {
  final List<Appointment> historicalAppointments;

  const AppointmentHistoryPage({
    super.key,
    required this.historicalAppointments,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Appointment History'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      body: historicalAppointments.isEmpty
          ? const Center(
              child: Text(
                'No completed or cancelled appointments found.',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: historicalAppointments.length,
              itemBuilder: (context, index) {
                final appointment = historicalAppointments[index];
                // Use the shared widget
                return AppointmentStatusCard(appointment: appointment);
              },
            ),
    );
  }
}