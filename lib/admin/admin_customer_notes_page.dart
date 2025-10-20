// Replace the code in lib/admin/admin_customer_notes_page.dart with this

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/customer_model.dart';

class AdminCustomerNotesPage extends StatefulWidget {
  final Customer customer;
  const AdminCustomerNotesPage({super.key, required this.customer});

  @override
  State<AdminCustomerNotesPage> createState() => _AdminCustomerNotesPageState();
}

class _AdminCustomerNotesPageState extends State<AdminCustomerNotesPage> {
  final TextEditingController _noteController = TextEditingController();
  bool _isSaving = false;

  // --- NEW: Reference to the customer's notes subcollection ---
  CollectionReference get _notesCollection => FirebaseFirestore.instance
      .collection('users') // Store notes under a 'users' collection
      .doc(widget.customer.uid) // Use customer's unique ID
      .collection('notes'); // Create a 'notes' subcollection

  // --- NEW: Function to add a note to Firestore ---
  Future<void> _addNote() async {
    if (_noteController.text.isEmpty) return; // Don't save empty notes

    setState(() { _isSaving = true; });

    try {
      await _notesCollection.add({
        'text': _noteController.text,
        'timestamp': FieldValue.serverTimestamp(), // Use server time
      });
      _noteController.clear();
      FocusScope.of(context).unfocus(); // Hide keyboard
    } catch (e) {
       if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(backgroundColor: Colors.red, content: Text('Failed to add note: $e')),
         );
       }
    } finally {
       if (mounted) {
          setState(() { _isSaving = false; });
       }
    }
  }

  // --- NEW: Function to delete a note from Firestore ---
  Future<void> _deleteNote(String noteId) async {
    try {
      await _notesCollection.doc(noteId).delete();
    } catch (e) {
       if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(backgroundColor: Colors.red, content: Text('Failed to delete note: $e')),
         );
       }
    }
  }


  @override
  Widget build(BuildContext context) {
    // --- NEW: Stream to listen for notes ---
    final Stream<QuerySnapshot> notesStream = _notesCollection
        .orderBy('timestamp', descending: true) // Show newest first
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: Text('Notes for ${widget.customer.name}'),
      ),
      body: Column(
        children: [
          // 1. List of Existing Notes (using StreamBuilder)
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: notesStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error loading notes: ${snapshot.error}'));
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No notes added yet.'));
                }

                // Display notes from Firestore
                return ListView.builder(
                  padding: const EdgeInsets.all(16.0),
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    final doc = snapshot.data!.docs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final noteText = data['text'] ?? '';
                    // Optional: Format timestamp if needed

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12.0),
                      child: ListTile(
                        leading: const Icon(Icons.note),
                        title: Text(noteText),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () => _deleteNote(doc.id), // Call delete function
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // 2. Add New Note Section
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _noteController,
                    decoration: const InputDecoration(
                      labelText: 'Add a new note...',
                      border: OutlineInputBorder(),
                    ),
                    enabled: !_isSaving, // Disable while saving
                  ),
                ),
                const SizedBox(width: 12),
                _isSaving
                    ? const CircularProgressIndicator()
                    : ElevatedButton(
                        onPressed: _addNote, // Call save function
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16.0),
                          backgroundColor: Colors.pink, // Themed button
                          foregroundColor: Colors.white,
                        ),
                        child: const Icon(Icons.add),
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}