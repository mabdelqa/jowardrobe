import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/product_service.dart';
import '../../services/favorite_service.dart';
import '../../models/product_model.dart';
import '../../core/constants/app_colors.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/product_card.dart';
import 'product_details_screen.dart';

class SearchResultsScreen extends StatefulWidget {
  const SearchResultsScreen({super.key});

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  String _searchQuery = '';
  final _searchController = TextEditingController();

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
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(8),
          ),
          child: TextField(
            controller: _searchController,
            autofocus: true,
            style: const TextStyle(color: AppColors.textPrimary),
            cursorColor: AppColors.primary,
            textAlignVertical: TextAlignVertical.center,
            decoration: const InputDecoration(
              hintText: 'Search clothes, stores...',
              hintStyle: TextStyle(color: AppColors.textSecondary),
              prefixIcon: Icon(Icons.search, color: AppColors.textSecondary),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
            onChanged: (val) {
              setState(() {
                _searchQuery = val.toLowerCase();
              });
            },
          ),
        ),
        actions: [
          if (_searchQuery.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                _searchController.clear();
                setState(() => _searchQuery = '');
              },
            ),
        ],
      ),
      body: _searchQuery.isEmpty
          ? const EmptyStateWidget(
              imageAsset: 'assets/images/placeholder_product.png',
              title: 'Search JoWardrobe',
              subtitle: 'Find your favorite clothes and accessories.',
            )
          : FutureBuilder<List<ProductModel>>(
              future: context.read<ProductService>().getActiveProducts(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingWidget(message: 'Searching...');
                }
                if (snapshot.hasError) {
                  return const ErrorStateWidget(errorMessage: 'Search failed.');
                }

                final allProducts = snapshot.data ?? [];

                final filtered = allProducts.where((p) {
                  return p.nameLowercase.contains(_searchQuery);
                }).toList();

                if (filtered.isEmpty) {
                  return const EmptyStateWidget(
                    imageAsset: 'assets/images/empty_products.png',
                    title: 'No products match your search.',
                    subtitle: 'Try different keywords.',
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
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
    );
  }
}
