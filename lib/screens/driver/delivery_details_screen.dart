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
import 'driver_dashboard_screen.dart';

class DeliveryDetailsScreen extends StatefulWidget {
  final String orderId;

  const DeliveryDetailsScreen({super.key, required this.orderId});

  @override
  State<DeliveryDetailsScreen> createState() => _DeliveryDetailsScreenState();
}

class _DeliveryDetailsScreenState extends State<DeliveryDetailsScreen> {
  bool _isUpdating = false;
  bool _isAccepting = false;

  Future<void> _acceptDelivery(OrderModel order, String driverId) async {
    if (_isAccepting) return;

    setState(() => _isAccepting = true);
    try {
      await context.read<OrderService>().acceptDelivery(
        orderId: order.orderId,
        driverId: driverId,
      );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Delivery accepted.')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _isAccepting = false);
    }
  }

  Future<void> _updateDeliveryStatus(
    OrderModel order,
    String nextStatus,
  ) async {
    if (!_isAllowedDeliveryTransition(order.orderStatus, nextStatus)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid delivery status transition.')),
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Delivery status updated.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update delivery: $e')),
        );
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
        body: ErrorStateWidget(
          errorMessage: 'Please log in to view delivery details.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Delivery Details')),
      body: StreamBuilder<OrderModel?>(
        stream: context.read<OrderService>().streamOrderById(widget.orderId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingWidget(message: 'Loading delivery...');
          }
          if (snapshot.hasError) {
            return const ErrorStateWidget(
              errorMessage: 'Failed to load delivery.',
            );
          }

          final order = snapshot.data;
          if (order == null) {
            return const ErrorStateWidget(errorMessage: 'Order not found.');
          }
          final isUnassignedReady =
              order.orderStatus == 'readyForDelivery' &&
              (order.driverId == null || order.driverId!.trim().isEmpty);
          final isAssignedToCurrentDriver = order.driverId == user.uid;
          if (!isUnassignedReady && !isAssignedToCurrentDriver) {
            return const ErrorStateWidget(
              errorMessage: 'This delivery is assigned to another driver.',
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SectionCard(
                title: 'Order',
                children: [
                  _InfoRow(label: 'Order Number', value: order.orderNumber),
                  _InfoRow(
                    label: 'Status',
                    valueWidget: DriverStatusBadge(status: order.orderStatus),
                  ),
                  _InfoRow(
                    label: 'Payment Method',
                    value: paymentLabel(order.paymentMethod),
                  ),
                  _InfoRow(
                    label: 'Payment Status',
                    value: statusLabel(order.paymentStatus),
                  ),
                  _InfoRow(
                    label: 'Total',
                    value: Formatters.currency(order.total),
                  ),
                ],
              ),
              const SizedBox(height: 12),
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
                title: 'Items',
                children: order.items
                    .map((item) => _DeliveryItemTile(item: item))
                    .toList(),
              ),
              const SizedBox(height: 12),
              _SectionCard(
                title: 'Actions',
                children: [
                  _DeliveryActions(
                    order: order,
                    isAvailable: isUnassignedReady,
                    isUpdating: _isUpdating,
                    isAccepting: _isAccepting,
                    onAccept: () => _acceptDelivery(order, user.uid),
                    onUpdate: (status) => _updateDeliveryStatus(order, status),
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

class _DeliveryActions extends StatelessWidget {
  final OrderModel order;
  final bool isAvailable;
  final bool isUpdating;
  final bool isAccepting;
  final VoidCallback onAccept;
  final ValueChanged<String> onUpdate;

  const _DeliveryActions({
    required this.order,
    required this.isAvailable,
    required this.isUpdating,
    required this.isAccepting,
    required this.onAccept,
    required this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    if (isAvailable) {
      return CustomButton(
        text: 'Accept Delivery',
        isLoading: isAccepting,
        backgroundColor: AppColors.secondary,
        onPressed: isAccepting ? null : onAccept,
      );
    }

    final nextStatus = _nextDeliveryStatus(order.orderStatus);
    if (nextStatus == null) {
      return Text(_lockedDeliveryMessage(order.orderStatus));
    }

    return CustomButton(
      text: nextStatus == 'outForDelivery'
          ? 'Mark Out for Delivery'
          : 'Mark Delivered',
      isLoading: isUpdating,
      backgroundColor: driverStatusColor(nextStatus),
      onPressed: isUpdating ? null : () => onUpdate(nextStatus),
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
                  value == null || value!.isEmpty ? '-' : value!,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
          ),
        ],
      ),
    );
  }
}

class _DeliveryItemTile extends StatelessWidget {
  final OrderItemModel item;

  const _DeliveryItemTile({required this.item});

  @override
  Widget build(BuildContext context) {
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

String? _nextDeliveryStatus(String currentStatus) {
  switch (currentStatus) {
    case 'assignedToDriver':
      return 'outForDelivery';
    case 'outForDelivery':
      return 'delivered';
    default:
      return null;
  }
}

bool _isAllowedDeliveryTransition(String currentStatus, String nextStatus) {
  return _nextDeliveryStatus(currentStatus) == nextStatus;
}

String _lockedDeliveryMessage(String status) {
  switch (status) {
    case 'delivered':
      return 'This delivery has been completed.';
    case 'cancelled':
      return 'This order has been cancelled.';
    case 'pending':
    case 'accepted':
    case 'preparing':
      return 'This order is not ready for driver delivery updates yet.';
    default:
      return 'No driver updates are available for this delivery.';
  }
}
