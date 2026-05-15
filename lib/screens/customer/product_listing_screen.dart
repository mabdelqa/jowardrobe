import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/product_service.dart';
import '../../services/favorite_service.dart';
import '../../core/constants/app_colors.dart';
import '../../models/product_model.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/product_card.dart';
import 'product_details_screen.dart';

class ProductListingScreen extends StatefulWidget {
  final String? initialCategory;
  final String initialAudience;

  const ProductListingScreen({
    super.key,
    this.initialCategory,
    this.initialAudience = 'all',
  });

  @override
  State<ProductListingScreen> createState() => _ProductListingScreenState();
}

class _ProductListingScreenState extends State<ProductListingScreen> {
  String? _selectedCategory;
  late String _selectedAudience;
  String _sortOption = 'Newest';

  Future<void> _toggleFavorite(ProductModel product, bool isFavorite) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please login first.')));
      return;
    }

    try {
      final favoriteService = context.read<FavoriteService>();
      if (isFavorite) {
        await favoriteService.removeFavorite(userId: user.uid, productId: product.productId);
      } else {
        await favoriteService.addFavorite(userId: user.uid, product: product);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to update favorite.')));
    }
  }

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
    _selectedAudience = _normalizeAudience(widget.initialAudience);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_selectedCategory ?? _audienceTitle(_selectedAudience)),
      ),
      body: Column(
        children: [
          _buildAudienceTabs(),
          LayoutBuilder(
            builder: (context, constraints) {
              final sortDropdown = DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Sort By',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  isDense: true,
                ),
                isExpanded: true,
                initialValue: _sortOption,
                items: const [
                  DropdownMenuItem(value: 'Newest', child: Text('Newest', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'Price: Low to High', child: Text('Price ↑', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'Price: High to Low', child: Text('Price ↓', overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _sortOption = val);
                },
              );

              final categoryDropdown = DropdownButtonFormField<String?>(
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  isDense: true,
                ),
                isExpanded: true,
                initialValue: _selectedCategory,
                items: const [
                  DropdownMenuItem(value: null, child: Text('All', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'T-Shirts', child: Text('T-Shirts', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'Hoodies', child: Text('Hoodies', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'Pants', child: Text('Pants', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'Dresses', child: Text('Dresses', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'Shoes', child: Text('Shoes', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'Accessories', child: Text('Accessories', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'Jackets', child: Text('Jackets', overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (val) => setState(() => _selectedCategory = val),
              );

              if (constraints.maxWidth < 420) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Column(
                    children: [
                      SizedBox(width: double.infinity, child: sortDropdown),
                      const SizedBox(height: 10),
                      SizedBox(width: double.infinity, child: categoryDropdown),
                    ],
                  ),
                );
              }

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Row(
                  children: [
                    Expanded(child: sortDropdown),
                    const SizedBox(width: 12),
                    Expanded(child: categoryDropdown),
                  ],
                ),
              );
            },
          ),
          Expanded(
            child: FutureBuilder<List<ProductModel>>(
              future: context.read<ProductService>().getActiveProducts(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingWidget(message: 'Loading products...');
                }
                if (snapshot.hasError) {
                  return const ErrorStateWidget(errorMessage: 'Failed to load products.');
                }

                final allProducts = snapshot.data ?? [];

                // Filter locally
                var filtered = allProducts.where((p) {
                  if (_selectedAudience != 'all' && p.audience != _selectedAudience) return false;
                  if (_selectedCategory != null && p.category != _selectedCategory) return false;
                  return true;
                }).toList();

                // Sort locally
                if (_sortOption == 'Newest') {
                  filtered.sort((a, b) => (b.createdAt?.millisecondsSinceEpoch ?? 0).compareTo(a.createdAt?.millisecondsSinceEpoch ?? 0));
                } else if (_sortOption == 'Price: Low to High') {
                  filtered.sort((a, b) => (a.discountPrice ?? a.price).compareTo(b.discountPrice ?? b.price));
                } else if (_sortOption == 'Price: High to Low') {
                  filtered.sort((a, b) => (b.discountPrice ?? b.price).compareTo(a.discountPrice ?? a.price));
                }

                if (filtered.isEmpty) {
                  return const EmptyStateWidget(
                    imageAsset: 'assets/images/empty_products.png',
                    title: 'No products found.',
                    subtitle: 'Try changing your filters.',
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.7,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final product = filtered[index];
                    final userId = FirebaseAuth.instance.currentUser?.uid;

                    final validImages = product.imageUrls
                        .map((url) => url.trim())
                        .where((url) => url.isNotEmpty)
                        .where((url) => url.startsWith('http://') || url.startsWith('https://'))
                        .where((url) => !url.contains('placeholder_product'))
                        .where((url) => !url.contains('assets/images'))
                        .toList();
                    final firstImage = validImages.isNotEmpty ? validImages.first : null;

                    if (userId != null) {
                      return StreamBuilder<bool>(
                        stream: context.read<FavoriteService>().streamIsFavorite(userId: userId, productId: product.productId),
                        builder: (context, snapshot) {
                          final isFav = snapshot.data ?? false;
                          return ProductCard(
                            title: product.name,
                            price: product.price,
                            discountPrice: product.discountPrice,
                            imageUrl: firstImage,
                            category: product.category,
                            stock: product.stock,
                            showFavorite: true,
                            isFavorite: isFav,
                            onFavoriteTap: () => _toggleFavorite(product, isFav),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => ProductDetailsScreen(productId: product.productId)),
                              );
                            },
                          );
                        },
                      );
                    }

                    return ProductCard(
                      title: product.name,
                      price: product.price,
                      discountPrice: product.discountPrice,
                      imageUrl: firstImage,
                      category: product.category,
                      stock: product.stock,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => ProductDetailsScreen(productId: product.productId)),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAudienceTabs() {
    const tabs = [
      ('all', 'All'),
      ('women', 'Women'),
      ('kids', 'Kids'),
      ('men', 'Men'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: tabs.map((tab) {
          final selected = _selectedAudience == tab.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 24),
            child: InkWell(
              onTap: () => setState(() => _selectedAudience = tab.$1),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tab.$2,
                      style: TextStyle(
                        color: selected ? AppColors.primary : Colors.grey,
                        fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      height: 2,
                      width: 28,
                      color: selected ? AppColors.primary : Colors.transparent,
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  String _normalizeAudience(String value) {
    const allowed = {'all', 'women', 'kids', 'men'};
    return allowed.contains(value) ? value : 'all';
  }

  String _audienceTitle(String value) {
    switch (value) {
      case 'women':
        return 'Women';
      case 'kids':
        return 'Kids';
      case 'men':
        return 'Men';
      default:
        return 'All Products';
    }
  }
}
