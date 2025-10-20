// Paste this code into lib/admin/admin_add_edit_product_page.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // For number input formatter
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product_model.dart';

class AdminAddEditProductPage extends StatefulWidget {
  final Product? product; // Existing product for editing

  const AdminAddEditProductPage({super.key, this.product});

  @override
  State<AdminAddEditProductPage> createState() => _AdminAddEditProductPageState();
}

class _AdminAddEditProductPageState extends State<AdminAddEditProductPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _priceController;
  late TextEditingController _imageUrlController;
  late TextEditingController _quantityController;
  late TextEditingController _newCategoryController; // For "Other" category

  bool get _isEditing => widget.product != null;
  bool _isLoading = false;
  bool _isFetchingCategories = true; // State for loading categories

  // State for categories dropdown
  List<String> _categories = ['Chudidar', 'Saree', 'Jewels']; // Default hardcoded
  final String _otherCategoryValue = 'Other...'; // Special value for dropdown
  String? _selectedCategory;
  bool _showNewCategoryField = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: _isEditing ? widget.product!.name : '');
    _descriptionController = TextEditingController(text: _isEditing ? widget.product!.description : '');
    _priceController = TextEditingController(text: _isEditing ? widget.product!.price.toString() : '');
    _imageUrlController = TextEditingController(text: _isEditing ? widget.product!.imageUrl : '');
    _quantityController = TextEditingController(text: _isEditing ? widget.product!.quantity.toString() : ''); // Initialize quantity
    _newCategoryController = TextEditingController();

    // Fetch categories from Firestore and set initial dropdown value
    _fetchCategories();
  }

  // --- NEW: Fetch Categories from Firestore ---
  Future<void> _fetchCategories() async {
    // Keep defaults, add from Firestore
    List<String> fetchedCategories = ['Chudidar', 'Saree', 'Jewels'];
    try {
      final snapshot = await FirebaseFirestore.instance.collection('categories').get();
      // Add category names (document IDs) from Firestore
      fetchedCategories.addAll(snapshot.docs.map((doc) => doc.id).toList());
    } catch (e) {
      print("Error fetching categories: $e");
      // Use defaults if fetch fails
    } finally {
      if (mounted) {
        setState(() {
          // Use a Set to remove duplicates, add 'Other', convert back to List
          _categories = {...fetchedCategories, _otherCategoryValue}.toList();
          // Set initial value if editing and category exists
          if (_isEditing && _categories.contains(widget.product!.category)) {
            _selectedCategory = widget.product!.category;
          } else if (!_isEditing && _categories.isNotEmpty) {
             // Default to first category if adding new product
             // _selectedCategory = _categories.first; // Optional: Default selection
          }
          _isFetchingCategories = false;
        });
      }
    }
  }


  Future<void> _saveForm() async {
    if (_formKey.currentState!.validate()) {
      setState(() { _isLoading = true; });

      // Determine the final category
      String finalCategory = _selectedCategory ?? 'Uncategorized'; // Default if none selected
      bool isNewCategory = false;
      if (_selectedCategory == _otherCategoryValue && _newCategoryController.text.isNotEmpty) {
        finalCategory = _newCategoryController.text.trim();
        isNewCategory = true;
      }

      // Ensure a category is selected or entered
      if (finalCategory == 'Uncategorized' || (_selectedCategory == _otherCategoryValue && _newCategoryController.text.isEmpty)) {
         ScaffoldMessenger.of(context).showSnackBar( const SnackBar(backgroundColor: Colors.red, content: Text('Please select or enter a category.')),);
         setState(() { _isLoading = false; });
         return;
      }


      try {
        // Save the new category to the 'categories' collection if needed
        if (isNewCategory) {
           // Use set with merge to avoid overwriting if it somehow exists
           await FirebaseFirestore.instance.collection('categories').doc(finalCategory).set({}, SetOptions(merge: true));
           print("Saved new category: $finalCategory");
        }

        final productData = {
          'name': _nameController.text.trim(),
          'description': _descriptionController.text.trim(),
          'price': double.tryParse(_priceController.text) ?? 0.0,
          'imageUrl': _imageUrlController.text.trim().isNotEmpty ? _imageUrlController.text.trim() : 'icon',
          'category': finalCategory,
          'quantity': int.tryParse(_quantityController.text) ?? 0,
        };

        if (_isEditing) {
          await FirebaseFirestore.instance.collection('products').doc(widget.product!.id).update(productData);
          if (mounted) ScaffoldMessenger.of(context).showSnackBar( const SnackBar(backgroundColor: Colors.green, content: Text('Product updated successfully!')),);
        } else {
          await FirebaseFirestore.instance.collection('products').add(productData);
          if (mounted) ScaffoldMessenger.of(context).showSnackBar( const SnackBar(backgroundColor: Colors.green, content: Text('Product added successfully!')),);
        }

        if (mounted) Navigator.of(context).pop();

      } catch (error) {
        if(mounted) ScaffoldMessenger.of(context).showSnackBar( SnackBar(backgroundColor: Colors.red, content: Text('Failed to save product: $error')),);
      } finally {
        if (mounted) setState(() { _isLoading = false; });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Product' : 'Add New Product'),
        actions: [ if (_isLoading || _isFetchingCategories) const Padding(padding: EdgeInsets.all(16.0), child: CircularProgressIndicator(color: Colors.white)) else IconButton(icon: const Icon(Icons.save), onPressed: _saveForm), ],
      ),
      body: _isFetchingCategories // Show loading while categories load
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField( controller: _nameController, decoration: const InputDecoration(labelText: 'Product Name', border: OutlineInputBorder(), prefixIcon: Icon(Icons.checkroom)), validator: (value) { if (value == null || value.isEmpty) return 'Please enter a product name'; return null; },),
                    const SizedBox(height: 16),
                    TextFormField( controller: _descriptionController, decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder(), prefixIcon: Icon(Icons.description)), maxLines: 4, validator: (value) { if (value == null || value.isEmpty) return 'Please enter a description'; return null; },),
                    const SizedBox(height: 16),
                    TextFormField( controller: _priceController, decoration: const InputDecoration(labelText: 'Price', border: OutlineInputBorder(), prefixIcon: Icon(Icons.currency_rupee)), keyboardType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))] , validator: (value) { if (value == null || value.isEmpty) return 'Please enter a price'; if (double.tryParse(value) == null) return 'Please enter a valid number'; return null; },),
                    const SizedBox(height: 16),

                    // --- NEW: Quantity Field ---
                    TextFormField(
                       controller: _quantityController,
                       decoration: const InputDecoration(labelText: 'Total Quantity Available', border: OutlineInputBorder(), prefixIcon: Icon(Icons.inventory_2_outlined)),
                       keyboardType: TextInputType.number,
                       inputFormatters: [FilteringTextInputFormatter.digitsOnly], // Only allow whole numbers
                       validator: (value) {
                          if (value == null || value.isEmpty) return 'Please enter quantity';
                          if (int.tryParse(value) == null) return 'Please enter a valid whole number';
                          return null;
                       },
                    ),
                    const SizedBox(height: 16),

                    // --- NEW: Category Dropdown ---
                    DropdownButtonFormField<String>(
                      value: _selectedCategory,
                      decoration: const InputDecoration(
                         labelText: 'Category',
                         border: OutlineInputBorder(),
                         prefixIcon: Icon(Icons.category),
                      ),
                      hint: const Text('Select Category'),
                      items: _categories.map((String category) {
                        return DropdownMenuItem<String>(
                          value: category,
                          child: Text(category),
                        );
                      }).toList(),
                      onChanged: (newValue) {
                        setState(() {
                          _selectedCategory = newValue;
                          // Show the text field if "Other..." is selected
                          _showNewCategoryField = (newValue == _otherCategoryValue);
                        });
                      },
                      validator: (value) => (value == null || value.isEmpty) ? 'Please select a category' : null,
                    ),
                    const SizedBox(height: 16),

                    // --- NEW: "Other" Category Text Field ---
                    // Animated visibility based on dropdown selection
                    AnimatedSwitcher(
                       duration: const Duration(milliseconds: 300),
                       child: _showNewCategoryField
                         ? TextFormField(
                             key: const ValueKey('newCategoryField'), // Key for animation
                             controller: _newCategoryController,
                             decoration: const InputDecoration(
                                labelText: 'New Category Name',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.create),
                             ),
                             validator: (value) {
                                if (_showNewCategoryField && (value == null || value.isEmpty)) {
                                   return 'Please enter the new category name';
                                }
                                return null;
                             },
                           )
                         : const SizedBox.shrink(key: ValueKey('emptyCategoryField')), // Use SizedBox.shrink to hide
                    ),
                    // Add SizedBox even when hidden to maintain spacing consistency
                    if (_showNewCategoryField) const SizedBox(height: 16),


                    TextFormField( controller: _imageUrlController, decoration: const InputDecoration( labelText: 'Image URL', hintText: 'Paste link to image here', border: OutlineInputBorder(), prefixIcon: Icon(Icons.link),), keyboardType: TextInputType.url,),
                    const SizedBox(height: 24),

                    _isLoading ? const Center(child: CircularProgressIndicator()) : ElevatedButton( style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16), textStyle: const TextStyle(fontSize: 18)), onPressed: _saveForm, child: const Text('Save Product'),),
                  ],
                ),
              ),
            ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose(); _descriptionController.dispose(); _priceController.dispose();
    _imageUrlController.dispose(); _quantityController.dispose(); _newCategoryController.dispose();
    super.dispose();
  }
}