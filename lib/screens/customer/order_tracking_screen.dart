import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/order_model.dart';
import '../../services/auth_service.dart';
import '../../services/order_service.dart';
import '../../services/review_service.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_widget.dart';
import 'product_review_screen.dart';

class OrderTrackingScreen extends StatelessWidget {
  final String orderId;

  const OrderTrackingScreen({super.key, required this.orderId});

  static const List<String> _timeline = [
    'pending',
    'accepted',
    'preparing',
    'readyForDelivery',
    'assignedToDriver',
    'outForDelivery',
    'delivered',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Track Order')),
      body: StreamBuilder<OrderModel?>(
        stream: context.read<OrderService>().streamOrderById(orderId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingWidget(message: 'Loading order...');
          }
          if (snapshot.hasError) {
            return const ErrorStateWidget(
              errorMessage: 'Failed to load order.',
            );
          }
          final order = snapshot.data;
          if (order == null) {
            return const ErrorStateWidget(errorMessage: 'Order not found.');
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SummaryCard(order: order),
              const SizedBox(height: 16),
              if (order.orderStatus == 'cancelled')
                const _CancelledCard()
              else
                _TimelineCard(status: order.orderStatus),
              if (order.orderStatus == 'readyForDelivery' &&
                  (order.driverId == null || order.driverId!.isEmpty)) ...[
                const SizedBox(height: 16),
                const _DriverPlaceholder(),
              ],
              const SizedBox(height: 16),
              Text(
                'Items',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...order.items.map((item) => _OrderItemTile(order: order, item: item)),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final OrderModel order;

  const _SummaryCard({required this.order});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              order.orderNumber,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _InfoRow(label: 'Total', value: Formatters.currency(order.total)),
            _InfoRow(
              label: 'Payment',
              value: _paymentLabel(order.paymentMethod),
            ),
            _InfoRow(label: 'Status', value: _statusLabel(order.orderStatus)),
            _InfoRow(label: 'Address', value: order.deliveryAddress),
          ],
        ),
      ),
    );
  }
}

class _TimelineCard extends StatelessWidget {
  final String status;

  const _TimelineCard({required this.status});

  @override
  Widget build(BuildContext context) {
    final currentIndex = OrderTrackingScreen._timeline.indexOf(status);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Order Status',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...OrderTrackingScreen._timeline.asMap().entries.map((entry) {
              final index = entry.key;
              final value = entry.value;
              final isCompleted = currentIndex >= index;
              final isCurrent = currentIndex == index;
              return _TimelineStep(
                label: _statusLabel(value),
                isCompleted: isCompleted,
                isCurrent: isCurrent,
                isLast: index == OrderTrackingScreen._timeline.length - 1,
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  final String label;
  final bool isCompleted;
  final bool isCurrent;
  final bool isLast;

  const _TimelineStep({
    required this.label,
    required this.isCompleted,
    required this.isCurrent,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final color = isCompleted ? AppColors.success : Colors.grey;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            CircleAvatar(
              radius: 12,
              backgroundColor: color,
              child: Icon(
                isCompleted ? Icons.check : Icons.circle,
                size: 12,
                color: Colors.white,
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 32,
                color: isCompleted ? AppColors.success : Colors.grey.shade300,
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              label,
              style: TextStyle(
                fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                color: isCompleted ? null : Colors.grey[600],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _OrderItemTile extends StatelessWidget {
  final OrderModel order;
  final OrderItemModel item;

  const _OrderItemTile({required this.order, required this.item});

  @override
  Widget build(BuildContext context) {
    final canReview = order.orderStatus == 'delivered';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          children: [
            ListTile(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: item.imageUrl.trim().isEmpty
                      ? const _ImageFallback()
                      : Image.network(
                          item.imageUrl.trim(),
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const _ImageFallback(),
                        ),
                ),
              ),
              title: Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text(
                'Size: ${item.selectedSize.isEmpty ? '-' : item.selectedSize}  Color: ${item.selectedColor.isEmpty ? '-' : item.selectedColor}',
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'x${item.quantity}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(Formatters.currency(item.price)),
                ],
              ),
            ),
            if (canReview)
              _ReviewAction(order: order, item: item),
          ],
        ),
      ),
    );
  }
}

class _ReviewAction extends StatelessWidget {
  final OrderModel order;
  final OrderItemModel item;

  const _ReviewAction({required this.order, required this.item});

  @override
  Widget build(BuildContext context) {
    final userId = context.read<AuthService>().currentUser?.uid;
    if (userId == null) return const SizedBox.shrink();

    return FutureBuilder<bool>(
      future: context.read<ReviewService>().hasUserReviewedProductInOrder(
            userId: userId,
            orderId: order.orderId,
            productId: item.productId,
          ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }

        final reviewed = snapshot.data ?? false;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Align(
            alignment: Alignment.centerRight,
            child: reviewed
                ? const Chip(
                    label: Text('Reviewed'),
                    avatar: Icon(Icons.check, size: 18),
                  )
                : TextButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProductReviewScreen(
                            orderId: order.orderId,
                            productId: item.productId,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.rate_review_outlined),
                    label: const Text('Review Product'),
                  ),
          ),
        );
      },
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

class _CancelledCard extends StatelessWidget {
  const _CancelledCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.error.withOpacity(0.08),
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.cancel_outlined, color: AppColors.error),
            SizedBox(width: 12),
            Expanded(child: Text('This order has been cancelled.')),
          ],
        ),
      ),
    );
  }
}

class _DriverPlaceholder extends StatelessWidget {
  const _DriverPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.delivery_dining_outlined),
            SizedBox(width: 12),
            Expanded(child: Text('Waiting for a driver to accept delivery.')),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: TextStyle(color: Colors.grey[700])),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

String _paymentLabel(String value) {
  if (value == 'cashOnDelivery') return 'Cash on Delivery';
  if (value == 'onlinePayment') return 'Online Payment';
  return value;
}

String _statusLabel(String value) {
  switch (value) {
    case 'readyForDelivery':
      return 'Ready for Delivery';
    case 'assignedToDriver':
      return 'Driver Assigned';
    case 'outForDelivery':
      return 'Out for Delivery';
    default:
      return value.isEmpty
          ? '-'
          : '${value[0].toUpperCase()}${value.substring(1)}';
  }
}
