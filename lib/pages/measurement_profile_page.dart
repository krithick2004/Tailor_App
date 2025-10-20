// Paste this code into lib/pages/measurement_profile_page.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class MeasurementProfilePage extends StatefulWidget {
  const MeasurementProfilePage({super.key});

  @override
  State<MeasurementProfilePage> createState() => _MeasurementProfilePageState();
}

class _MeasurementProfilePageState extends State<MeasurementProfilePage> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  // Controllers for all measurement fields
  final Map<String, TextEditingController> _controllers = {
    'bust': TextEditingController(),
    'waist': TextEditingController(),
    'hips': TextEditingController(),
    'shoulder': TextEditingController(),
    'sleeveLength': TextEditingController(),
    'inseam': TextEditingController(),
  };

  // Reference to the user's measurement document
  DocumentReference? get _measurementDocRef {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    // We'll store measurements in a 'measurements' collection
    return FirebaseFirestore.instance.collection('measurements').doc(user.uid);
  }

  @override
  void initState() {
    super.initState();
    _loadMeasurements();
  }

  // Load existing measurements from Firestore
  Future<void> _loadMeasurements() async {
    if (_measurementDocRef == null) return;
    try {
      final doc = await _measurementDocRef!.get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        _controllers.forEach((key, controller) {
          controller.text = data[key]?.toString() ?? '';
        });
      }
    } catch (e) {
      print("Error loading measurements: $e");
    }
  }

  // Save the form data to Firestore
  Future<void> _saveMeasurements() async {
    if (_formKey.currentState!.validate()) {
      if (_measurementDocRef == null) return;

      setState(() { _isLoading = true; });

      try {
        final Map<String, dynamic> dataToSave = {};
        _controllers.forEach((key, controller) {
          dataToSave[key] = double.tryParse(controller.text) ?? 0.0;
        });

        // Use .set() to create or overwrite the document
        await _measurementDocRef!.set(dataToSave);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(backgroundColor: Colors.green, content: Text('Measurements saved!')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(backgroundColor: Colors.red, content: Text('Failed to save: $e')),
          );
        }
      } finally {
        if (mounted) {
          setState(() { _isLoading = false; });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Measurement Profile'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Save your measurements for faster bookings. All values in inches.',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 24),
              _buildMeasurementField('bust', 'Bust'),
              _buildMeasurementField('waist', 'Waist'),
              _buildMeasurementField('hips', 'Hips'),
              _buildMeasurementField('shoulder', 'Shoulder Width'),
              _buildMeasurementField('sleeveLength', 'Sleeve Length'),
              _buildMeasurementField('inseam', 'Inseam (for pants)'),
              const SizedBox(height: 32),
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        textStyle: const TextStyle(fontSize: 18),
                      ),
                      onPressed: _saveMeasurements,
                      child: const Text('Save Profile'),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMeasurementField(String key, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: TextFormField(
        controller: _controllers[key],
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: (value) {
          if (value != null && value.isNotEmpty && double.tryParse(value) == null) {
            return 'Please enter a valid number';
          }
          return null; // No error
        },
      ),
    );
  }

  @override
  void dispose() {
    _controllers.forEach((key, controller) {
      controller.dispose();
    });
    super.dispose();
  }
}