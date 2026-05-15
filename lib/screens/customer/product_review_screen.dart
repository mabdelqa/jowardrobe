import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/order_model.dart';
import '../../services/auth_service.dart';
import '../../services/order_service.dart';
import '../../services/review_service.dart';
import '../../services/user_service.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_widget.dart';

class ProductReviewScreen extends StatefulWidget {
  final String orderId;
  final String productId;

  const ProductReviewScreen({
    super.key,
    required this.orderId,
    required this.productId,
  });

  @override
  State<ProductReviewScreen> createState() => _ProductReviewScreenState();
}

class _ProductReviewScreenState extends State<ProductReviewScreen> {
  final _commentController = TextEditingController();
  double _rating = 0;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit(OrderModel order, OrderItemModel item) async {
    if (_rating < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a rating.')),
      );
      return;
    }

    final comment = _commentController.text.trim();
    if (comment.isNotEmpty && comment.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Comment must be at least 3 characters.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final authUser = context.read<AuthService>().currentUser;
      final appUser = await context.read<UserService>().getCurrentUserData();
      if (authUser == null || appUser == null || authUser.uid != order.customerId) {
        throw 'Access denied.';
      }

      await context.read<ReviewService>().createReview(
            productId: item.productId,
            orderId: order.orderId,
            userId: authUser.uid,
            userName: appUser.fullName,
            rating: _rating,
            comment: comment,
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Review submitted successfully.')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = context.watch<AuthService>().currentUser;
    if (currentUser == null) {
      return const Scaffold(
        body: ErrorStateWidget(errorMessage: 'Please log in to review products.'),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Review Product')),
      body: FutureBuilder<OrderModel?>(
        future: context.read<OrderService>().getOrderById(widget.orderId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingWidget(message: 'Loading order...');
          }
          if (snapshot.hasError) {
            return const ErrorStateWidget(errorMessage: 'Failed to load order.');
          }

          final order = snapshot.data;
          if (order == null) {
            return const ErrorStateWidget(errorMessage: 'Order not found.');
          }
          if (order.customerId != currentUser.uid) {
            return const ErrorStateWidget(errorMessage: 'Access denied.');
          }
          if (order.orderStatus != 'delivered') {
            return const ErrorStateWidget(
              errorMessage: 'You can review this product after delivery.',
            );
          }

          final matchingItems = order.items
              .where((item) => item.productId == widget.productId)
              .toList();
          if (matchingItems.isEmpty) {
            return const ErrorStateWidget(
              errorMessage: 'This product is not part of the order.',
            );
          }
          final item = matchingItems.first;

          return FutureBuilder<bool>(
            future: context.read<ReviewService>().hasUserReviewedProductInOrder(
                  userId: currentUser.uid,
                  orderId: order.orderId,
                  productId: item.productId,
                ),
            builder: (context, reviewedSnapshot) {
              if (reviewedSnapshot.connectionState == ConnectionState.waiting) {
                return const LoadingWidget(message: 'Checking review status...');
              }
              if (reviewedSnapshot.data == true) {
                return const ErrorStateWidget(
                  errorMessage: 'You already reviewed this product.',
                );
              }

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _ProductSummary(item: item),
                  const SizedBox(height: 24),
                  Text(
                    'Rating',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: List.generate(5, (index) {
                      final value = index + 1;
                      return IconButton(
                        onPressed: () => setState(() => _rating = value.toDouble()),
                        icon: Icon(
                          value <= _rating ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: _commentController,
                    label: 'Comment',
                    hintText: 'Optional',
                    maxLines: 4,
                  ),
                  const SizedBox(height: 24),
                  CustomButton(
                    text: 'Submit Review',
                    isLoading: _isSubmitting,
                    onPressed: () => _submit(order, item),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _ProductSummary extends StatelessWidget {
  final OrderItemModel item;

  const _ProductSummary({required this.item});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 72,
                height: 72,
                child: item.imageUrl.trim().isEmpty
                    ? const _ImageFallback()
                    : Image.network(
                        item.imageUrl.trim(),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const _ImageFallback(),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text('Size: ${item.selectedSize.isEmpty ? '-' : item.selectedSize}'),
                  Text('Color: ${item.selectedColor.isEmpty ? '-' : item.selectedColor}'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback();

  @override
  Widget build(BuildContext context) {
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
