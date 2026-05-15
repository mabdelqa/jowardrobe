import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/favorite_service.dart';
import '../../services/product_service.dart';
import '../../models/favorite_item_model.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../core/utils/formatters.dart';
import '../../core/constants/app_colors.dart';
import 'product_details_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(body: ErrorStateWidget(errorMessage: 'Please log in to view favorites.'));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('My Favorites')),
      body: StreamBuilder<List<FavoriteItemModel>>(
        stream: context.read<FavoriteService>().streamFavorites(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingWidget(message: 'Loading favorites...');
          }
          if (snapshot.hasError) {
            return const ErrorStateWidget(errorMessage: 'Failed to load favorites.');
          }

          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return EmptyStateWidget(
              imageAsset: 'assets/images/empty_favorites.png',
              title: 'No favorites yet.',
              subtitle: 'Tap the ♥ icon on any product to save it here.',
              action: TextButton.icon(
                icon: const Icon(Icons.shopping_bag_outlined),
                label: const Text('Browse Products'),
                onPressed: () => Navigator.pop(context),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: items.length,
            itemBuilder: (context, index) {
              return _FavoriteItemCard(item: items[index], userId: user.uid);
            },
          );
        },
      ),
    );
  }
}

class _FavoriteItemCard extends StatelessWidget {
  final FavoriteItemModel item;
  final String userId;

  const _FavoriteItemCard({required this.item, required this.userId});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 60,
            height: 60,
            child: item.imageUrl.trim().isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: item.imageUrl.trim(),
                    fit: BoxFit.cover,
                    placeholder: (context, url) => const Center(child: CircularProgressIndicator()),
                    errorWidget: (context, url, error) => _buildFallback(),
                  )
                : _buildFallback(),
          ),
        ),
        title: Text(item.name,
            style: const TextStyle(fontWeight: FontWeight.bold),
            maxLines: 2,
            overflow: TextOverflow.ellipsis),
        subtitle: Text(Formatters.currency(item.price),
            style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.open_in_new_outlined),
              tooltip: 'View Product',
              onPressed: () async {
                // Check if product still exists before navigating
                final productService = context.read<ProductService>();
                final products = await productService.getActiveProducts();
                final exists = products.any((p) => p.productId == item.productId);
                if (!context.mounted) return;
                if (exists) {
                  Navigator.push(context, MaterialPageRoute(
                      builder: (_) => ProductDetailsScreen(productId: item.productId)));
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('This product is no longer available.')));
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.favorite, color: Colors.red),
              tooltip: 'Remove from favorites',
              onPressed: () async {
                await context.read<FavoriteService>().removeFavorite(
                    userId: userId, productId: item.productId);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFallback() {
    return Image.asset(
      'assets/images/placeholder_product.png',
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => const ColoredBox(
        color: Color(0xFFF0F0F0),
        child: Icon(Icons.inventory_2_outlined, color: Colors.grey),
      ),
    );
  }
}
