// Replace the code in lib/admin/admin_bookings_calendar_page.dart with this

import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // <-- 1. IMPORT Firestore
import '../models/appointment_model.dart';

class AdminBookingsCalendarPage extends StatefulWidget {
  const AdminBookingsCalendarPage({super.key});

  @override
  State<AdminBookingsCalendarPage> createState() => _AdminBookingsCalendarPageState();
}

class _AdminBookingsCalendarPageState extends State<AdminBookingsCalendarPage> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  Map<DateTime, List<Appointment>> _events = {}; // Initialize as empty
  bool _isLoading = true; // Loading state

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    // 2. Load appointments from Firestore when the page loads
    _loadAppointmentsFromFirestore();
  }

  // --- 3. NEW FUNCTION to fetch and group appointments ---
  Future<void> _loadAppointmentsFromFirestore() async {
    setState(() { _isLoading = true; }); // Start loading
    Map<DateTime, List<Appointment>> events = {};
    try {
      // Fetch ALL appointments (you might filter this later if needed)
      QuerySnapshot snapshot = await FirebaseFirestore.instance.collection('appointments').get();

      for (var doc in snapshot.docs) {
        Appointment appointment = Appointment.fromSnapshot(doc);
        var date = DateUtils.dateOnly(appointment.date);
        if (events[date] == null) {
          events[date] = [];
        }
        events[date]!.add(appointment);
      }
    } catch (e) {
      print("Error loading appointments: $e");
      // Optionally show a SnackBar error
    }

    setState(() {
      _events = events; // Update the events map
      _isLoading = false; // Stop loading
    });
  }

  List<Appointment> _getEventsForDay(DateTime day) {
    return _events[DateUtils.dateOnly(day)] ?? [];
  }

  void _onDaySelected(DateTime selectedDay, DateTime focusedDay) {
    if (!isSameDay(_selectedDay, selectedDay)) {
      setState(() { _selectedDay = selectedDay; _focusedDay = focusedDay; });
      final selectedAppointments = _getEventsForDay(selectedDay);
      _showAppointmentsForDay(selectedAppointments);
    }
  }

  void _showAppointmentsForDay(List<Appointment> appointments) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text( 'Appointments on ${MaterialLocalizations.of(context).formatShortDate(_selectedDay!)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold), ),
              const Divider(height: 24),
              if (appointments.isEmpty)
                const Center( child: Padding( padding: EdgeInsets.all(20.0), child: Text('No appointments for this day.'), ), )
              else
                Expanded(
                  child: ListView.builder(
                    itemCount: appointments.length,
                    itemBuilder: (context, index) {
                      final appointment = appointments[index];
                      Color statusColor;
                      switch(appointment.status){
                        case AppointmentStatus.confirmed: statusColor = Colors.green; break;
                        case AppointmentStatus.completed: statusColor = Colors.blue; break;
                        default: statusColor = Colors.orange; // Pending, cancelled, etc.
                      }
                      return ListTile(
                        title: Text(appointment.serviceName),
                        subtitle: Text('Time: ${appointment.time}'),
                        trailing: Text( appointment.status.name.toUpperCase(), style: TextStyle( fontWeight: FontWeight.bold, color: statusColor, ), ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // 4. Show loading indicator while fetching
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      child: Column(
        children: [
          TableCalendar(
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            onDaySelected: _onDaySelected,
            eventLoader: _getEventsForDay,
            calendarStyle: CalendarStyle(
              markerDecoration: const BoxDecoration( color: Colors.pink, shape: BoxShape.circle, ),
              todayDecoration: BoxDecoration( color: Colors.pink.withOpacity(0.5), shape: BoxShape.circle, ),
              selectedDecoration: const BoxDecoration( color: Colors.pink, shape: BoxShape.circle, ),
            ),
          ),
          const SizedBox(height: 16),
          const Padding( padding: EdgeInsets.symmetric(horizontal: 16.0), child: Text( 'Tap a date to see appointments.', style: TextStyle(fontSize: 16, color: Colors.grey), textAlign: TextAlign.center, ), ),
        ],
      ),
    );
  }
}