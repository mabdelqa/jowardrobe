import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/order_model.dart';
import '../../services/order_service.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_widget.dart';

class StoreOrderDetailsScreen extends StatefulWidget {
  final String orderId;

  const StoreOrderDetailsScreen({super.key, required this.orderId});

  @override
  State<StoreOrderDetailsScreen> createState() =>
      _StoreOrderDetailsScreenState();
}

class _StoreOrderDetailsScreenState extends State<StoreOrderDetailsScreen> {
  bool _isUpdating = false;

  Future<void> _updateStatus(OrderModel order, String nextStatus) async {
    if (!_isAllowedTransition(order.orderStatus, nextStatus)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid status transition.')),
      );
      return;
    }

    setState(() => _isUpdating = true);
    try {
      await context.read<OrderService>().updateOrderStatus(
        orderId: order.orderId,
        status: nextStatus,
      );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Order status updated.')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to update order: $e')));
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        body: ErrorStateWidget(errorMessage: 'Please log in to view orders.'),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Order Details')),
      body: StreamBuilder<OrderModel?>(
        stream: context.read<OrderService>().streamOrderById(widget.orderId),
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
          if (order.storeOwnerId != user.uid) {
            return const ErrorStateWidget(errorMessage: 'Access denied.');
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SectionCard(
                title: 'Customer',
                children: [
                  _InfoRow(label: 'Name', value: order.customerName),
                  _InfoRow(label: 'Phone', value: order.customerPhone),
                  _InfoRow(label: 'Address', value: order.deliveryAddress),
                ],
              ),
              const SizedBox(height: 12),
              _SectionCard(
                title: 'Order',
                children: [
                  _InfoRow(label: 'Order Number', value: order.orderNumber),
                  _InfoRow(
                    label: 'Status',
                    valueWidget: _StatusBadge(status: order.orderStatus),
                  ),
                  _InfoRow(
                    label: 'Payment Method',
                    value: _paymentLabel(order.paymentMethod),
                  ),
                  _InfoRow(
                    label: 'Payment Status',
                    value: _label(order.paymentStatus),
                  ),
                  _InfoRow(
                    label: 'Subtotal',
                    value: Formatters.currency(order.subtotal),
                  ),
                  _InfoRow(
                    label: 'Delivery Fee',
                    value: Formatters.currency(order.deliveryFee),
                  ),
                  _InfoRow(
                    label: 'Total',
                    value: Formatters.currency(order.total),
                  ),
                  _InfoRow(
                    label: 'Created',
                    value: Formatters.date(order.createdDate),
                  ),
                  if (order.orderStatus == 'readyForDelivery' ||
                      order.orderStatus == 'assignedToDriver' ||
                      order.orderStatus == 'outForDelivery' ||
                      order.orderStatus == 'delivered')
                    _InfoRow(
                      label: 'Driver',
                      value: order.driverId == null || order.driverId!.isEmpty
                          ? 'Waiting for driver to accept delivery.'
                          : 'Driver assigned.',
                    ),
                ],
              ),
              const SizedBox(height: 12),
              _SectionCard(
                title: 'Items',
                children: order.items
                    .map((item) => _OrderItemTile(item: item))
                    .toList(),
              ),
              const SizedBox(height: 12),
              _SectionCard(
                title: 'Actions',
                children: [
                  _StatusActions(
                    order: order,
                    isUpdating: _isUpdating,
                    onUpdate: (status) => _updateStatus(order, status),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StatusActions extends StatelessWidget {
  final OrderModel order;
  final bool isUpdating;
  final ValueChanged<String> onUpdate;

  const _StatusActions({
    required this.order,
    required this.isUpdating,
    required this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    final nextStatuses = _nextStatuses(order.orderStatus);
    if (nextStatuses.isEmpty) {
      return Text(_lockedStatusMessage(order.orderStatus));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: nextStatuses.map((status) {
        final isCancel = status == 'cancelled';
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: CustomButton(
            text: _actionLabel(status),
            isLoading: isUpdating,
            isOutlined: isCancel,
            backgroundColor: isCancel ? null : statusColor(status),
            onPressed: isUpdating ? null : () => onUpdate(status),
          ),
        );
      }).toList(),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SectionCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String? value;
  final Widget? valueWidget;

  const _InfoRow({required this.label, this.value, this.valueWidget});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(label, style: TextStyle(color: Colors.grey[700])),
          ),
          const SizedBox(width: 12),
          Expanded(
            child:
                valueWidget ??
                Text(
                  value ?? '-',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
          ),
        ],
      ),
    );
  }
}

class _OrderItemTile extends StatelessWidget {
  final OrderItemModel item;

  const _OrderItemTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final lineTotal = item.price * item.quantity;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 58,
              height: 58,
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
                  style: const TextStyle(fontWeight: FontWeight.w700),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  'Size: ${item.selectedSize.isEmpty ? '-' : item.selectedSize}  Color: ${item.selectedColor.isEmpty ? '-' : item.selectedColor}',
                  style: TextStyle(color: Colors.grey[700], fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  '${Formatters.currency(item.price)} x ${item.quantity}',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            Formatters.currency(lineTotal),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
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

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          _label(status),
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

List<String> _nextStatuses(String currentStatus) {
  switch (currentStatus) {
    case 'pending':
      return ['accepted', 'cancelled'];
    case 'accepted':
      return ['preparing', 'cancelled'];
    case 'preparing':
      return ['readyForDelivery', 'cancelled'];
    default:
      return const [];
  }
}

bool _isAllowedTransition(String currentStatus, String nextStatus) {
  return _nextStatuses(currentStatus).contains(nextStatus);
}

String _lockedStatusMessage(String status) {
  switch (status) {
    case 'readyForDelivery':
      return 'Ready for delivery. Waiting for driver to accept delivery.';
    case 'assignedToDriver':
      return 'Driver assigned.';
    case 'outForDelivery':
      return 'This order is out for delivery. Driver updates continue in Phase 11.';
    case 'delivered':
      return 'This order has been delivered.';
    case 'cancelled':
      return 'This order has been cancelled.';
    default:
      return 'No store-owner updates are available for this order.';
  }
}

String _actionLabel(String status) {
  switch (status) {
    case 'accepted':
      return 'Accept Order';
    case 'preparing':
      return 'Mark Preparing';
    case 'readyForDelivery':
      return 'Mark Ready for Delivery';
    case 'cancelled':
      return 'Cancel Order';
    default:
      return _label(status);
  }
}

Color statusColor(String status) {
  switch (status) {
    case 'pending':
      return AppColors.warning;
    case 'accepted':
    case 'preparing':
      return AppColors.info;
    case 'readyForDelivery':
      return AppColors.secondary;
    case 'assignedToDriver':
      return AppColors.info;
    case 'outForDelivery':
      return AppColors.accent;
    case 'delivered':
      return AppColors.success;
    case 'cancelled':
      return AppColors.error;
    default:
      return AppColors.primary;
  }
}

String _paymentLabel(String value) {
  if (value == 'cashOnDelivery') return 'Cash on Delivery';
  if (value == 'onlinePayment') return 'Online Payment';
  return _label(value);
}

String _label(String value) {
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
