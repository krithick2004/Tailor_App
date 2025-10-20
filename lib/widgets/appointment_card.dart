// Paste this code into lib/widgets/appointment_card.dart

import 'package:flutter/material.dart';
import '../models/appointment_model.dart';

// This is the shared widget, now in its own file
class AppointmentStatusCard extends StatelessWidget {
  final Appointment appointment;
  const AppointmentStatusCard({super.key, required this.appointment});

  // Helper function to get color and icon based on status
  Map<String, dynamic> _getStatusDetails(AppointmentStatus status) {
    switch (status) {
      case AppointmentStatus.confirmed:
        return {'color': Colors.green, 'icon': Icons.check_circle};
      case AppointmentStatus.completed:
        return {'color': Colors.blue, 'icon': Icons.done_all};
      case AppointmentStatus.cancelled:
        return {'color': Colors.red, 'icon': Icons.cancel};
      case AppointmentStatus.pending:
      default:
        return {'color': Colors.orange, 'icon': Icons.hourglass_top};
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusDetails = _getStatusDetails(appointment.status);
    final statusText =
        appointment.status.toString().split('.').last.toUpperCase();
    final formattedDate =
        MaterialLocalizations.of(context).formatShortDate(appointment.date);

    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 16),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Icon(
          statusDetails['icon'],
          color: statusDetails['color'],
          size: 40,
        ),
        title: Text(
          appointment.serviceName,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Text(
          'On $formattedDate at ${appointment.time}',
          style: const TextStyle(color: Colors.black54),
        ),
        trailing: Text(
          statusText,
          style: TextStyle(
            color: statusDetails['color'],
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}