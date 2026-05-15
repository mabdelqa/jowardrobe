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

class InventoryManagementScreen extends StatefulWidget {
  const InventoryManagementScreen({super.key});

  @override
  State<InventoryManagementScreen> createState() => _InventoryManagementScreenState();
}

class _InventoryManagementScreenState extends State<InventoryManagementScreen> {
  String? _currentUserUid;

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

  Future<void> _updateStock(ProductModel product, int newStock, ProductService productService) async {
    if (newStock < 0) return;
    try {
      final updatedProduct = product.copyWith(stock: newStock);
      await productService.updateProduct(updatedProduct);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Stock updated.')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to update stock: $e')));
      }
    }
  }

  void _showManualStockUpdateDialog(ProductModel product, ProductService productService) {
    final controller = TextEditingController(text: product.stock.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Update Stock - ${product.name}'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'New Stock Level'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final newStock = int.tryParse(controller.text.trim());
              if (newStock != null && newStock >= 0) {
                Navigator.pop(ctx);
                _updateStock(product, newStock, productService);
              }
            },
            child: const Text('Save'),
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
        title: const Text('Inventory Management'),
      ),
      body: StreamBuilder<List<ProductModel>>(
        stream: productService.streamProductsByOwner(_currentUserUid!),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingWidget();
          }
          if (snapshot.hasError) {
            return const ErrorStateWidget(errorMessage: 'Failed to load inventory.');
          }

          final products = (snapshot.data ?? []).where((p) => p.status != 'deleted').toList();

          if (products.isEmpty) {
            return const EmptyStateWidget(
              imageAsset: AppAssets.emptyProducts,
              title: 'No Inventory',
              subtitle: 'No active products found in your store.',
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final product = products[index];
              return _buildInventoryItem(product, productService);
            },
          );
        },
      ),
    );
  }

  Widget _buildInventoryItem(ProductModel product, ProductService productService) {
    String stockStatusText;
    Color stockStatusColor;

    if (product.stock == 0) {
      stockStatusText = 'Out of Stock';
      stockStatusColor = AppColors.error;
    } else if (product.stock <= 5) {
      stockStatusText = 'Low Stock';
      stockStatusColor = AppColors.warning;
    } else {
      stockStatusText = 'In Stock';
      stockStatusColor = AppColors.success;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    product.name,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Chip(
                  label: Text(stockStatusText, style: const TextStyle(fontSize: 10, color: Colors.white)),
                  backgroundColor: stockStatusColor,
                  padding: EdgeInsets.zero,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Current Stock', style: TextStyle(color: Colors.grey, fontSize: 12)),
                    Text(product.stock.toString(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 24)),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline, color: AppColors.error),
                      onPressed: product.stock > 0 ? () => _updateStock(product, product.stock - 1, productService) : null,
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline, color: AppColors.success),
                      onPressed: () => _updateStock(product, product.stock + 1, productService),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit, color: AppColors.info),
                      onPressed: () => _showManualStockUpdateDialog(product, productService),
                    ),
                  ],
                ),
              ],
            ),
            if (product.stock > 0) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => _updateStock(product, 0, productService),
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                  child: const Text('Mark Out of Stock'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
