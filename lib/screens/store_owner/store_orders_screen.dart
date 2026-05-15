import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/order_model.dart';
import '../../services/order_service.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_widget.dart';
import 'store_order_details_screen.dart';

class StoreOrdersScreen extends StatefulWidget {
  const StoreOrdersScreen({super.key});

  @override
  State<StoreOrdersScreen> createState() => _StoreOrdersScreenState();
}

class _StoreOrdersScreenState extends State<StoreOrdersScreen> {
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
      appBar: AppBar(title: const Text('Orders')),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              scrollDirection: Axis.horizontal,
              itemCount: _statuses.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final status = _statuses[index];
                return ChoiceChip(
                  label: Text(_statusLabel(status)),
                  selected: _filter == status,
                  onSelected: (_) => setState(() => _filter = status),
                );
              },
            ),
          ),
          Expanded(
            child: StreamBuilder<List<OrderModel>>(
              stream: context.read<OrderService>().streamStoreOrders(user.uid),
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
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    return _StoreOrderCard(
                      order: order,
                      onOpen: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                StoreOrderDetailsScreen(orderId: order.orderId),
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

class _StoreOrderCard extends StatelessWidget {
  final OrderModel order;
  final VoidCallback onOpen;

  const _StoreOrderCard({required this.order, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onOpen,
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
              _InfoLine(
                icon: Icons.person_outline,
                text: '${order.customerName} • ${order.customerPhone}',
              ),
              const SizedBox(height: 6),
              _InfoLine(
                icon: Icons.shopping_bag_outlined,
                text:
                    '${order.items.length} item${order.items.length == 1 ? '' : 's'}',
              ),
              const SizedBox(height: 6),
              _InfoLine(
                icon: Icons.payments_outlined,
                text:
                    '${_paymentLabel(order.paymentMethod)} • ${_statusLabel(order.paymentStatus)}',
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
                    onPressed: onOpen,
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: const Text('Open Details'),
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

class _InfoLine extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoLine({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey[700]),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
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
  return _statusLabel(value);
}

String _statusLabel(String value) {
  switch (value) {
    case 'all':
      return 'All';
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
