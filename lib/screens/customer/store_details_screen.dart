import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/store_service.dart';
import '../../services/product_service.dart';
import '../../models/store_model.dart';
import '../../models/product_model.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/product_card.dart';
import 'product_details_screen.dart';

import 'package:firebase_auth/firebase_auth.dart';
import '../../services/favorite_service.dart';

class StoreDetailsScreen extends StatefulWidget {
  final String storeId;

  const StoreDetailsScreen({super.key, required this.storeId});

  @override
  State<StoreDetailsScreen> createState() => _StoreDetailsScreenState();
}

class _StoreDetailsScreenState extends State<StoreDetailsScreen> {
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
    return FutureBuilder<StoreModel?>(
      future: context.read<StoreService>().getStoreById(widget.storeId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: LoadingWidget(message: 'Loading store...'));
        }
        if (snapshot.hasError || snapshot.data == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Store')),
            body: const ErrorStateWidget(errorMessage: 'Store not found.'),
          );
        }

        final store = snapshot.data!;

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 200,
                pinned: true,
                flexibleSpace: FlexibleSpaceBar(
                  title: Text(store.storeName, style: const TextStyle(color: Colors.white, shadows: [Shadow(color: Colors.black, blurRadius: 4)])),
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      store.bannerUrl != null && store.bannerUrl!.startsWith('http')
                          ? Image.network(store.bannerUrl!, fit: BoxFit.cover)
                          : Image.asset('assets/images/placeholder_banner.png', fit: BoxFit.cover),
                      Container(color: Colors.black26),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundImage: store.logoUrl != null && store.logoUrl!.startsWith('http')
                                ? NetworkImage(store.logoUrl!)
                                : const AssetImage('assets/images/placeholder_store.png') as ImageProvider,
                            onBackgroundImageError: (_, __) {},
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(store.storeName, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.location_on, size: 14, color: Colors.grey),
                                    const SizedBox(width: 4),
                                    Expanded(child: Text(store.location, style: const TextStyle(color: Colors.grey))),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.star, size: 14, color: Colors.amber),
                                    const SizedBox(width: 4),
                                    Text(store.rating.toStringAsFixed(1), style: const TextStyle(color: Colors.grey)),
                                  ],
                                )
                              ],
                            ),
                          )
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(store.description, style: Theme.of(context).textTheme.bodyMedium),
                      const SizedBox(height: 24),
                      Text('Products', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
              FutureBuilder<List<ProductModel>>(
                future: context.read<ProductService>().getProductsByStore(widget.storeId),
                builder: (context, prodSnapshot) {
                  if (prodSnapshot.connectionState == ConnectionState.waiting) {
                    return const SliverToBoxAdapter(child: LoadingWidget());
                  }
                  if (prodSnapshot.hasError) {
                    return const SliverToBoxAdapter(child: ErrorStateWidget(errorMessage: 'Failed to load products.'));
                  }

                  final products = prodSnapshot.data ?? [];
                  if (products.isEmpty) {
                    return const SliverToBoxAdapter(
                      child: EmptyStateWidget(
                        imageAsset: 'assets/images/empty_products.png',
                        title: 'No products in this store yet.',
                        subtitle: 'Check back later.',
                      ),
                    );
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    sliver: SliverGrid(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.7,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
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
                        childCount: products.length,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
