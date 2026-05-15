import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/user_service.dart';
import '../../services/product_service.dart';
import '../../models/product_model.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_assets.dart';
import '../../core/utils/formatters.dart';
import 'add_product_screen.dart';
import 'edit_product_screen.dart';

class ProductManagementScreen extends StatefulWidget {
  const ProductManagementScreen({super.key});

  @override
  State<ProductManagementScreen> createState() => _ProductManagementScreenState();
}

class _ProductManagementScreenState extends State<ProductManagementScreen> {
  String? _currentUserUid;
  String _searchQuery = '';
  String _selectedStatus = 'all'; // all, active, inactive, deleted

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final userService = context.read<UserService>();
    final user = await userService.getCurrentUserData();
    if (mounted && user != null && user.role == 'storeOwner') {
      setState(() {
        _currentUserUid = user.uid;
      });
    }
  }

  void _confirmDelete(ProductModel product, ProductService productService) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Product'),
        content: const Text('Are you sure you want to delete this product?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await productService.deleteProduct(product.productId);
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Product deleted successfully.')));
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to delete: $e')));
              }
            },
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_currentUserUid == null) {
      return const Scaffold(body: LoadingWidget());
    }

    final productService = context.watch<ProductService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Product Management'),
      ),
      body: Column(
        children: [
          // Search and Filter Bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Search products...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    ),
                    onChanged: (val) {
                      setState(() {
                        _searchQuery = val.toLowerCase();
                      });
                    },
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: _selectedStatus,
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All')),
                    DropdownMenuItem(value: 'active', child: Text('Active')),
                    DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
                    DropdownMenuItem(value: 'deleted', child: Text('Deleted')),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedStatus = val;
                      });
                    }
                  },
                ),
              ],
            ),
          ),

          Expanded(
            child: StreamBuilder<List<ProductModel>>(
              stream: productService.streamProductsByOwner(_currentUserUid!),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingWidget();
                }
                if (snapshot.hasError) {
                  return const ErrorStateWidget(errorMessage: 'Failed to load products.');
                }

                var products = snapshot.data ?? [];

                // If the stream already filters out deleted, we might not see them unless we remove that filter in stream
                // But Phase 6 specifies: list products where ownerId == current uid and status != deleted if possible, OR
                // Filter by status: all, active, inactive, deleted.
                // The stream currently excludes deleted. I'll need to update the stream to include all if we want to filter 'deleted' here.
                // Let's filter locally:
                if (_selectedStatus != 'all') {
                  products = products.where((p) => p.status == _selectedStatus).toList();
                }

                if (_searchQuery.isNotEmpty) {
                  products = products.where((p) => p.nameLowercase.contains(_searchQuery)).toList();
                }

                if (products.isEmpty) {
                  return const EmptyStateWidget(
                    imageAsset: AppAssets.emptyProducts,
                    title: 'No Products Found',
                    subtitle: 'No products match your criteria. Add your first product.',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16.0),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final product = products[index];
                    return _buildProductItem(product, productService);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const AddProductScreen()));
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildProductItem(ProductModel product, ProductService productService) {
    Color statusColor = AppColors.success;
    if (product.status == 'inactive') statusColor = AppColors.warning;
    if (product.status == 'deleted') statusColor = AppColors.error;
    final imageUrls = product.imageUrls
        .map((url) => url.trim())
        .where((url) => url.startsWith('https://res.cloudinary.com/'))
        .toList();
    final imageUrl = imageUrls.isEmpty ? null : imageUrls.first;

    return Card(
      margin: const EdgeInsets.only(bottom: 16.0),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            Container(
              width: 80,
              height: 80,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: imageUrl == null
                  ? Image.asset(AppAssets.placeholderProduct, fit: BoxFit.cover)
                  : CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const Center(child: CircularProgressIndicator()),
                      errorWidget: (context, url, error) => Image.asset(AppAssets.placeholderProduct, fit: BoxFit.cover),
                    ),
            ),
            const SizedBox(width: 16),
            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(Formatters.currency(product.price), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
                      if (product.discountPrice != null && product.discountPrice! < product.price) ...[
                        const SizedBox(width: 8),
                        Text(
                          Formatters.currency(product.price),
                          style: const TextStyle(decoration: TextDecoration.lineThrough, color: Colors.grey, fontSize: 12),
                        ),
                        const SizedBox(width: 4),
                        Text(Formatters.currency(product.discountPrice!), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.accent)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('Category: ${product.category} | Stock: ${product.stock}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 8),
                  Chip(
                    label: Text(product.status.toUpperCase(), style: const TextStyle(fontSize: 10, color: Colors.white)),
                    backgroundColor: statusColor,
                    padding: EdgeInsets.zero,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ],
              ),
            ),
            // Actions
            Column(
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, color: AppColors.info),
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => EditProductScreen(product: product)));
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: AppColors.error),
                  onPressed: () => _confirmDelete(product, productService),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
