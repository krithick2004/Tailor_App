// Replace the code in lib/models/appointment_model.dart with this

import 'package:cloud_firestore/cloud_firestore.dart';

enum AppointmentStatus { 
  pending, 
  confirmed, 
  completed, 
  cancelled,
  pending_customer_approval 
}

class Appointment {
  final String id; // <-- ADDED ID
  final String userId; // <-- ADDED User ID (who booked it)
  final String serviceName;
  final String customerPhone; // <-- ADDED Phone
  final DateTime date;
  final String time; // Storing time as String is simpler for Firestore
  final AppointmentStatus status;
  // Optional: Add fields for admin proposed new date/time
  final DateTime? proposedDate;
  final String? proposedTime;

  Appointment({
    required this.id,
    required this.userId,
    required this.serviceName,
    required this.customerPhone,
    required this.date,
    required this.time,
    required this.status,
    this.proposedDate, // Optional
    this.proposedTime, // Optional
  });

  // Factory to create an Appointment from a Firestore document
  factory Appointment.fromSnapshot(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    // Convert the string status from Firestore to our enum
    AppointmentStatus status = AppointmentStatus.values.firstWhere(
      (e) => e.toString() == 'AppointmentStatus.${data['status']}',
      orElse: () => AppointmentStatus.pending,
    );

    return Appointment(
      id: doc.id,
      userId: data['userId'] ?? '',
      serviceName: data['serviceName'] ?? '',
      customerPhone: data['customerPhone'] ?? '',
      date: (data['date'] as Timestamp).toDate(),
      time: data['time'] ?? '',
      status: status,
      // Handle optional proposed date/time
      proposedDate: data['proposedDate'] != null ? (data['proposedDate'] as Timestamp).toDate() : null,
      proposedTime: data['proposedTime'],
    );
  }
}

// We no longer need the dummyAppointments list