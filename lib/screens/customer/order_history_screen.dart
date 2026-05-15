import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/order_model.dart';
import '../../screens/customer/order_tracking_screen.dart';
import '../../services/order_service.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_widget.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  String _filter = 'all';

  static const List<String> _statuses = [
    'all',
    'pending',
    'accepted',
    'preparing',
    'readyForDelivery',
    'assignedToDriver',
    'outForDelivery',
    'delivered',
    'cancelled',
  ];

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        body: ErrorStateWidget(errorMessage: 'Please log in to view orders.'),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('My Orders')),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              scrollDirection: Axis.horizontal,
              itemBuilder: (context, index) {
                final status = _statuses[index];
                return ChoiceChip(
                  label: Text(_statusLabel(status)),
                  selected: _filter == status,
                  onSelected: (_) => setState(() => _filter = status),
                );
              },
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemCount: _statuses.length,
            ),
          ),
          Expanded(
            child: StreamBuilder<List<OrderModel>>(
              stream: context.read<OrderService>().streamCustomerOrders(
                user.uid,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingWidget(message: 'Loading orders...');
                }
                if (snapshot.hasError) {
                  return const ErrorStateWidget(
                    errorMessage: 'Failed to load orders.',
                  );
                }

                final orders = (snapshot.data ?? [])
                    .where(
                      (order) =>
                          _filter == 'all' || order.orderStatus == _filter,
                    )
                    .toList();

                if (orders.isEmpty) {
                  return const EmptyStateWidget(
                    imageAsset: 'assets/images/empty_orders.png',
                    title: 'No orders yet.',
                    subtitle: 'Your order history will appear here.',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    return _OrderCard(
                      order: order,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                OrderTrackingScreen(orderId: order.orderId),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final OrderModel order;
  final VoidCallback onTap;

  const _OrderCard({required this.order, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final preview = order.items.isNotEmpty
        ? order.items.first.name
        : 'Order items';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.orderNumber,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          Formatters.date(order.createdDate),
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                  _StatusBadge(status: order.orderStatus),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '${order.items.length} item${order.items.length == 1 ? '' : 's'} • $preview',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    Formatters.currency(order.total),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextButton.icon(
                    onPressed: onTap,
                    icon: const Icon(Icons.route_outlined, size: 18),
                    label: const Text('Track'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        _statusLabel(status),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

Color _statusColor(String status) {
  switch (status) {
    case 'delivered':
      return AppColors.success;
    case 'cancelled':
      return AppColors.error;
    case 'outForDelivery':
    case 'readyForDelivery':
    case 'assignedToDriver':
      return AppColors.info;
    case 'preparing':
      return AppColors.warning;
    default:
      return AppColors.primary;
  }
}

String _statusLabel(String value) {
  switch (value) {
    case 'all':
      return 'All';
    case 'readyForDelivery':
      return 'Ready';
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
