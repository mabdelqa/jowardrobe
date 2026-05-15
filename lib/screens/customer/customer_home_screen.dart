import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/user_service.dart';
import '../../services/category_service.dart';
import '../../services/store_service.dart';
import '../../services/product_service.dart';
import '../../services/favorite_service.dart';
import '../../core/constants/app_colors.dart';
import '../../models/category_model.dart';
import '../../models/store_model.dart';
import '../../models/product_model.dart';
import '../../widgets/product_card.dart';
import '../../widgets/store_card.dart';
import 'customer_main_screen.dart';

import 'search_results_screen.dart';
import 'product_listing_screen.dart';
import 'product_details_screen.dart';
import 'store_details_screen.dart';

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  String _selectedAudience = 'all';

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
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: FutureBuilder(
          future: context.read<UserService>().getCurrentUserData(),
          builder: (context, snapshot) {
            final name = snapshot.data?.fullName.split(' ').first ?? 'User';
            return Text('Hello, $name!');
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.shopping_cart_outlined),
            onPressed: () {
              final state = context.findAncestorStateOfType<CustomerMainScreenState>();
              if (state != null) {
                state.updateIndex(3); // Index 3 is Cart
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search Bar Placeholder
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: GestureDetector(
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchResultsScreen()));
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search, color: Colors.grey),
                      const SizedBox(width: 8),
                      Text('Search clothes, stores...', style: TextStyle(color: Colors.grey.shade600)),
                    ],
                  ),
                ),
              ),
            ),

            _buildAudienceTabs(),

            // Categories Row
            _buildSectionHeader('Categories', () {
               Navigator.push(
                 context,
                 MaterialPageRoute(
                   builder: (_) => ProductListingScreen(
                     initialAudience: _selectedAudience,
                   ),
                 ),
               );
            }),
            SizedBox(
              height: 100,
              child: FutureBuilder<List<CategoryModel>>(
                future: context.read<CategoryService>().getActiveCategories(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final categories = snapshot.data ?? [];
                  if (categories.isEmpty) {
                    return const Center(child: Text('No categories available'));
                  }
                  return ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12.0),
                    itemCount: categories.length,
                    itemBuilder: (context, index) {
                      final cat = categories[index];
                      return GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ProductListingScreen(
                                initialCategory: cat.name,
                                initialAudience: _selectedAudience,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          width: 80,
                          margin: const EdgeInsets.symmetric(horizontal: 4.0),
                          child: Column(
                            children: [
                              CircleAvatar(
                                radius: 30,
                                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                                child: cat.localAssetName != null && cat.localAssetName!.isNotEmpty
                                  ? Image.asset('assets/images/${cat.localAssetName}', width: 40, height: 40, errorBuilder: (_,__,___) => const Icon(Icons.category))
                                  : (cat.imageUrl != null && cat.imageUrl!.isNotEmpty
                                      ? Image.network(cat.imageUrl!, width: 40, height: 40, errorBuilder: (_,__,___) => const Icon(Icons.category))
                                      : const Icon(Icons.category)),
                              ),
                              const SizedBox(height: 8),
                              Text(cat.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            // Featured Stores
            _buildSectionHeader('Featured Stores', null),
            FutureBuilder<List<StoreModel>>(
              future: context.read<StoreService>().getApprovedStores(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: Padding(padding: EdgeInsets.all(16.0), child: CircularProgressIndicator()));
                }
                final stores = snapshot.data ?? [];
                if (stores.isEmpty) {
                  return const Padding(padding: EdgeInsets.symmetric(horizontal: 16.0), child: Text('No stores available'));
                }
                return SizedBox(
                  height: 120,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12.0),
                    itemCount: stores.length,
                    itemBuilder: (context, index) {
                      final store = stores[index];
                      return Container(
                        width: 250,
                        margin: const EdgeInsets.symmetric(horizontal: 4.0),
                        child: StoreCard(
                          storeName: store.storeName,
                          imageUrl: store.logoUrl,
                          location: store.location,
                          rating: store.rating,
                          totalProducts: store.totalProducts,
                          onTap: () {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => StoreDetailsScreen(storeId: store.storeId)));
                          },
                        ),
                      );
                    },
                  ),
                );
              },
            ),

            const SizedBox(height: 16),

            // New Arrivals
            _buildSectionHeader('New Arrivals', () {
               Navigator.push(
                 context,
                 MaterialPageRoute(
                   builder: (_) => ProductListingScreen(
                     initialAudience: _selectedAudience,
                   ),
                 ),
               );
            }),
            FutureBuilder<List<ProductModel>>(
              future: context.read<ProductService>().getActiveProducts(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: Padding(padding: EdgeInsets.all(32.0), child: CircularProgressIndicator()));
                }
                final products = (snapshot.data ?? [])
                    .where((product) =>
                        _selectedAudience == 'all' ||
                        product.audience == _selectedAudience)
                    .toList();
                if (products.isEmpty) {
                  return const Padding(padding: EdgeInsets.all(16.0), child: Text('No products available'));
                }

                products.sort((a, b) => (b.createdAt?.millisecondsSinceEpoch ?? 0).compareTo(a.createdAt?.millisecondsSinceEpoch ?? 0));

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.7,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: products.length > 6 ? 6 : products.length,
                  itemBuilder: (context, index) {
                    final product = products[index];
                    final userId = FirebaseAuth.instance.currentUser?.uid;

                    final validImages = product.imageUrls
                        .map((url) => url.trim())
                        .where((url) => url.isNotEmpty)
                        .where((url) => url.startsWith('http://') || url.startsWith('https://'))
                        .where((url) => !url.contains('placeholder_product'))
                        .where((url) => !url.contains('assets/images'))
                        .toList();
                    final firstImage = validImages.isNotEmpty ? validImages.first : null;

                    Widget card = ProductCard(
                      title: product.name,
                      price: product.price,
                      discountPrice: product.discountPrice,
                      imageUrl: firstImage,
                      category: product.category,
                      stock: product.stock,
                      showFavorite: userId != null,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => ProductDetailsScreen(productId: product.productId)),
                        );
                      },
                    );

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

                    return card;
                  },
                );
              },
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, VoidCallback? onSeeAll) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          if (onSeeAll != null)
            TextButton(
              onPressed: onSeeAll,
              child: const Text('See All'),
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
      padding: const EdgeInsets.symmetric(horizontal: 16),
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
}
