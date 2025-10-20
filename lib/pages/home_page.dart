// Paste this code into lib/pages/home_page.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // Keep for ProductCard
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/cart_model.dart'; // Keep for ProductCard
import '../models/product_model.dart';
import 'product_detail_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String? _selectedCategory;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";
  List<String> _categories = ['All'];
  bool _isLoadingCategories = true;

  @override
  void initState() {
    super.initState();
    _fetchCategories();
    _searchController.addListener(() { setState(() { _searchQuery = _searchController.text.toLowerCase(); }); });
  }

  Future<void> _fetchCategories() async {
    List<String> fetchedCategories = ['All'];
    try {
      final snapshot = await FirebaseFirestore.instance.collection('categories').get();
      fetchedCategories.addAll(snapshot.docs.map((doc) => doc.id).toList());
    } catch (e) { print("Error fetching categories for home page: $e");
    } finally { if (mounted) { setState(() { _categories = fetchedCategories.toSet().toList(); _isLoadingCategories = false; }); } }
  }


  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Query productQuery = FirebaseFirestore.instance.collection('products');
    if (_selectedCategory != null && _selectedCategory != 'All') {
      productQuery = productQuery.where('category', isEqualTo: _selectedCategory);
    }
    final Stream<QuerySnapshot> productStream = productQuery.snapshots();

    return Column(
      children: [
        // --- Search Bar ---
        Padding( padding: const EdgeInsets.all(12.0), child: TextField( controller: _searchController, decoration: InputDecoration( hintText: 'Search products...', prefixIcon: const Icon(Icons.search), border: OutlineInputBorder(borderRadius: BorderRadius.circular(30.0)), filled: true, fillColor: Colors.white, suffixIcon: _searchQuery.isNotEmpty ? IconButton(icon: const Icon(Icons.clear), onPressed: () => _searchController.clear()) : null,),),),
        // --- Category Chips ---
        _isLoadingCategories ? const Padding(padding: EdgeInsets.all(8.0), child: Center(child: CircularProgressIndicator(strokeWidth: 2))) : Padding( padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0), child: SizedBox( height: 40, child: ListView.builder( scrollDirection: Axis.horizontal, itemCount: _categories.length, itemBuilder: (context, index) { final category = _categories[index]; final isSelected = category == _selectedCategory || (_selectedCategory == null && category == 'All'); return Padding( padding: const EdgeInsets.symmetric(horizontal: 4.0), child: ChoiceChip( label: Text(category), selected: isSelected, onSelected: (selected) { setState(() { _selectedCategory = selected ? category : null; }); }, selectedColor: Colors.pink[100],),);},),),),

        // --- Product Grid ---
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: productStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) { return const Center(child: CircularProgressIndicator()); }
              if (snapshot.hasError) { return Center(child: Text('Error: ${snapshot.error}')); }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) { return const Center(child: Text('No products found in this category.', style: TextStyle(fontSize: 18))); }

              final filteredDocs = snapshot.data!.docs.where((doc) { if (_searchQuery.isEmpty) return true; final data = doc.data() as Map<String, dynamic>; final name = (data['name'] as String?)?.toLowerCase() ?? ''; return name.contains(_searchQuery); }).toList();
              if (filteredDocs.isEmpty) { return const Center(child: Text('No products match your search.', style: TextStyle(fontSize: 18)));}

              // Return GridView
              return GridView.builder(
                padding: const EdgeInsets.all(10.0),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount( crossAxisCount: 2, crossAxisSpacing: 10.0, mainAxisSpacing: 10.0, childAspectRatio: 0.70,),
                itemCount: filteredDocs.length,
                itemBuilder: (context, index) {
                  var doc = filteredDocs[index];
                  final product = Product.fromSnapshot(doc);
                  return ProductCard(product: product);
                },
              ); // End GridView return
            },
          ),
        ),
      ],
    ); // End Column return
  }
}

// --- Product Card (Fully Defined) ---
class ProductCard extends StatelessWidget {
  final Product product;
  const ProductCard({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    // These imports ARE used here via Provider.of
    final cart = Provider.of<CartModel>(context, listen: false);
    bool isNetworkImage = product.imageUrl.startsWith('http');

    // Return GestureDetector
    return GestureDetector(
      onTap: () { Navigator.push( context, MaterialPageRoute(builder: (context) => ProductDetailPage(product: product)), ); },
      child: Card(
        elevation: 3, clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: isNetworkImage
                  ? Image.network( product.imageUrl, fit: BoxFit.cover, loadingBuilder: (context, child, loadingProgress) { if (loadingProgress == null) return child; return Center(child: CircularProgressIndicator( value: loadingProgress.expectedTotalBytes != null ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes! : null,));}, errorBuilder: (context, error, stackTrace) => Container(color: Colors.grey[200], child: const Icon(Icons.broken_image, color: Colors.grey)),)
                  : Container(color: Colors.blue[50], child: const Icon(Icons.checkroom, size: 80, color: Colors.blueGrey)),
            ),
            Padding( padding: const EdgeInsets.all(8.0), child: Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16), maxLines: 2, overflow: TextOverflow.ellipsis),),
            Padding( padding: const EdgeInsets.symmetric(horizontal: 8.0), child: Text('₹${product.price.toStringAsFixed(2)}', style: TextStyle(color: Colors.green[700], fontWeight: FontWeight.bold, fontSize: 15)),),
            Padding( padding: const EdgeInsets.fromLTRB(4, 0, 4, 4), child: TextButton.icon( icon: const Icon(Icons.add_shopping_cart, size: 18), label: const Text('Add to Cart'), onPressed: () { cart.add(product); ScaffoldMessenger.of(context).showSnackBar( SnackBar( content: Text('Added ${product.name} to cart!'), duration: const Duration(seconds: 1),),);},),)
          ],
        ),
      ),
    ); // End GestureDetector return
  }
}