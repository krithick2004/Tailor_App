// Paste this code into lib/admin/admin_appointments_tab.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/appointment_model.dart';

class AdminAppointmentsTab extends StatefulWidget {
  const AdminAppointmentsTab({super.key});

  @override
  State<AdminAppointmentsTab> createState() => _AdminAppointmentsTabState();
}

class _AdminAppointmentsTabState extends State<AdminAppointmentsTab>
    with SingleTickerProviderStateMixin {

  Future<void> _updateAppointmentStatus(String appointmentId, AppointmentStatus newStatus, {DateTime? newDate, String? newTime}) async {
    try {
      Map<String, dynamic> updateData = {'status': newStatus.name};
      if (newStatus == AppointmentStatus.pending_customer_approval && newDate != null && newTime != null) {
        updateData['proposedDate'] = Timestamp.fromDate(newDate);
        updateData['proposedTime'] = newTime;
        updateData['date'] = Timestamp.fromDate(newDate);
        updateData['time'] = newTime;
      }
      await FirebaseFirestore.instance.collection('appointments').doc(appointmentId).update(updateData);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: Colors.red, content: Text('Failed to update status: $e')));
      }
    }
  }

  Future<void> _showModifyDialog(Appointment appointment) async {
    DateTime initialDate = appointment.proposedDate ?? appointment.date;
    DateTime? newDate = await showDatePicker( context: context, initialDate: initialDate, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 60)),);
    if (!mounted || newDate == null) return;

    TimeOfDay initialTime = TimeOfDay.now();
    try {
        if (appointment.proposedTime != null || appointment.time.isNotEmpty) {
           final timeString = appointment.proposedTime ?? appointment.time;
           final timeParts = timeString.split(':');
           final hourMinute = timeParts[1].split(' ');
           int hour = int.parse(timeParts[0]);
           int minute = int.parse(hourMinute[0]);
           bool isPM = hourMinute.length > 1 && hourMinute[1].toUpperCase() == 'PM';
           if (isPM && hour < 12) hour += 12;
           if (!isPM && hour == 12) hour = 0;
           initialTime = TimeOfDay(hour: hour, minute: minute);
        }
    } catch (e) {
        initialTime = TimeOfDay.now();
    }

    TimeOfDay? newTime = await showTimePicker( context: context, initialTime: initialTime,);
    if (!mounted || newTime == null) return;

    String formattedTime = newTime.format(context);
    _updateAppointmentStatus( appointment.id, AppointmentStatus.pending_customer_approval, newDate: newDate, newTime: formattedTime,);
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          const TabBar(
            labelColor: Colors.pink, unselectedLabelColor: Colors.grey, indicatorColor: Colors.pink,
            tabs: [
              Tab(text: 'New Requests'), Tab(text: 'Confirmed'), Tab(text: 'History'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildAppointmentListStream([ AppointmentStatus.pending.name, AppointmentStatus.pending_customer_approval.name ]),
                _buildAppointmentListStream([AppointmentStatus.confirmed.name]),
                _buildAppointmentListStream([ AppointmentStatus.completed.name, AppointmentStatus.cancelled.name ]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppointmentListStream(List<String> statuses) {
    final Stream<QuerySnapshot> appointmentStream = FirebaseFirestore.instance
        .collection('appointments')
        .where('status', whereIn: statuses)
        .snapshots();

    return StreamBuilder<QuerySnapshot>(
      stream: appointmentStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) { return const Center(child: CircularProgressIndicator()); }
        if (snapshot.hasError) { return Center(child: Text('Something went wrong: ${snapshot.error}')); }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) { return Center( child: Text( 'No appointments in this category.', style: TextStyle(fontSize: 16, color: Colors.grey[600]),),); }

        return ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final doc = snapshot.data!.docs[index];
            final appointment = Appointment.fromSnapshot(doc);

            return AdminAppointmentCard(
              appointment: appointment,
              onConfirm: () => _updateAppointmentStatus(appointment.id, AppointmentStatus.confirmed),
              onComplete: () => _updateAppointmentStatus(appointment.id, AppointmentStatus.completed),
              onCancel: () => _updateAppointmentStatus(appointment.id, AppointmentStatus.cancelled),
              onModify: () => _showModifyDialog(appointment),
            );
          },
        );
      },
    );
  }
}

class AdminAppointmentCard extends StatelessWidget {
  final Appointment appointment;
  final VoidCallback onConfirm;
  final VoidCallback onComplete;
  final VoidCallback onCancel;
  final VoidCallback onModify;

  const AdminAppointmentCard({
    super.key, required this.appointment, required this.onConfirm,
    required this.onComplete, required this.onCancel, required this.onModify,
  });

   @override
  Widget build(BuildContext context) {
    final formattedDate = MaterialLocalizations.of(context).formatShortDate(appointment.date);
    final statusText = appointment.status.toString().split('.').last.toUpperCase().replaceAll('_', ' ');

    Color statusColor;
    switch (appointment.status) {
      case AppointmentStatus.pending: statusColor = Colors.orange; break;
      case AppointmentStatus.pending_customer_approval: statusColor = Colors.blueGrey; break;
      case AppointmentStatus.confirmed: statusColor = Colors.green; break;
      case AppointmentStatus.completed: statusColor = Colors.blue; break;
      case AppointmentStatus.cancelled: statusColor = Colors.red; break;
    }

    String proposedTimeText = '';
    if (appointment.status == AppointmentStatus.pending_customer_approval && appointment.proposedDate != null && appointment.proposedTime != null) {
        final formattedProposedDate = MaterialLocalizations.of(context).formatShortDate(appointment.proposedDate!);
        proposedTimeText = '\n(Proposed: $formattedProposedDate at ${appointment.proposedTime})';
    }

    return Card(
      elevation: 3, margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text( appointment.serviceName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),),
            const SizedBox(height: 8),
            const Text('Customer: (Fetch Name)', style: TextStyle(fontSize: 16)),
            Text( 'Phone: ${appointment.customerPhone}', style: const TextStyle(fontSize: 16),),
            const SizedBox(height: 8),
            Text( 'On $formattedDate at ${appointment.time}$proposedTimeText', style: const TextStyle(fontSize: 16, color: Colors.black54),),
            const SizedBox(height: 12),
            Text( 'Status: $statusText', style: TextStyle( fontSize: 16, fontWeight: FontWeight.bold, color: statusColor,),),
            const Divider(height: 24),
            _buildActionButtons(appointment.status),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons(AppointmentStatus status) {
    switch (status) {
      case AppointmentStatus.pending:
        return Row( mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [ ElevatedButton.icon(icon: const Icon(Icons.check, size: 18), label: const Text('Confirm'), style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white), onPressed: onConfirm), ElevatedButton.icon(icon: const Icon(Icons.edit, size: 18), label: const Text('Modify'), style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white), onPressed: onModify), ElevatedButton.icon(icon: const Icon(Icons.close, size: 18), label: const Text('Cancel'), style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white), onPressed: onCancel),],);
      case AppointmentStatus.pending_customer_approval:
         return Row( mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [ const Padding( padding: EdgeInsets.symmetric(vertical: 8.0), child: Text( 'Waiting for customer...', style: TextStyle(color: Colors.blueGrey, fontStyle: FontStyle.italic),),), ElevatedButton.icon(icon: const Icon(Icons.close, size: 18), label: const Text('Cancel'), style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white), onPressed: onCancel),],);
      case AppointmentStatus.confirmed:
        return Row( mainAxisAlignment: MainAxisAlignment.start, children: [ ElevatedButton.icon(icon: const Icon(Icons.done_all, size: 18), label: const Text('Mark as Completed'), style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white), onPressed: onComplete),],);
      case AppointmentStatus.completed:
      case AppointmentStatus.cancelled:
         return const SizedBox.shrink();
    }
  }
}