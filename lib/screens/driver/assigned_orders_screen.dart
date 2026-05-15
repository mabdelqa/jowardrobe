import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/order_model.dart';
import '../../services/order_service.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_widget.dart';
import 'delivery_details_screen.dart';
import 'driver_dashboard_screen.dart';

class AssignedOrdersScreen extends StatefulWidget {
  final bool embedded;

  const AssignedOrdersScreen({super.key, this.embedded = false});

  @override
  State<AssignedOrdersScreen> createState() => _AssignedOrdersScreenState();
}

class _AssignedOrdersScreenState extends State<AssignedOrdersScreen> {
  String _filter = 'all';

  static const List<String> _statuses = [
    'available',
    'myDeliveries',
    'assignedToDriver',
    'outForDelivery',
    'delivered',
  ];

  @override
  Widget build(BuildContext context) {
    final body = _buildBody(context);
    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(title: const Text('Assigned Orders')),
      body: body,
    );
  }

  Widget _buildBody(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const ErrorStateWidget(
        errorMessage: 'Please log in to view assigned orders.',
      );
    }

    return Column(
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
                label: Text(_filterLabel(status)),
                selected: _filter == status,
                onSelected: (_) => setState(() => _filter = status),
              );
            },
          ),
        ),
        Expanded(
          child: StreamBuilder<List<OrderModel>>(
            stream: context.read<OrderService>().streamAvailableDeliveries(),
            builder: (context, availableSnapshot) {
              if (availableSnapshot.connectionState ==
                  ConnectionState.waiting) {
                return const LoadingWidget(
                  message: 'Loading assigned orders...',
                );
              }
              if (availableSnapshot.hasError) {
                return const ErrorStateWidget(
                  errorMessage: 'Failed to load assigned deliveries.',
                );
              }

              return StreamBuilder<List<OrderModel>>(
                stream: context.read<OrderService>().streamDriverOrders(
                  user.uid,
                ),
                builder: (context, mySnapshot) {
                  if (mySnapshot.connectionState == ConnectionState.waiting) {
                    return const LoadingWidget(
                      message: 'Loading assigned orders...',
                    );
                  }
                  if (mySnapshot.hasError) {
                    return const ErrorStateWidget(
                      errorMessage: 'Failed to load assigned deliveries.',
                    );
                  }

                  final orders = _ordersForFilter(
                    availableSnapshot.data ?? [],
                    mySnapshot.data ?? [],
                  );

                  if (orders.isEmpty) {
                    return EmptyStateWidget(
                      imageAsset: 'assets/images/empty_orders.png',
                      title: _filter == 'available'
                          ? 'No available deliveries.'
                          : 'No assigned orders.',
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: orders.length,
                    itemBuilder: (context, index) {
                      final order = orders[index];
                      if (_filter == 'available') {
                        return AvailableDeliveryCard(order: order);
                      }
                      return DriverOrderCard(
                        order: order,
                        onOpen: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  DeliveryDetailsScreen(orderId: order.orderId),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  List<OrderModel> _ordersForFilter(
    List<OrderModel> availableOrders,
    List<OrderModel> myOrders,
  ) {
    if (_filter == 'available') return availableOrders;
    if (_filter == 'myDeliveries') {
      return myOrders.where(_isMyDeliveryStatus).toList();
    }
    return myOrders.where((order) => order.orderStatus == _filter).toList();
  }

  bool _isMyDeliveryStatus(OrderModel order) {
    return order.orderStatus == 'assignedToDriver' ||
        order.orderStatus == 'outForDelivery' ||
        order.orderStatus == 'delivered';
  }

  String _filterLabel(String value) {
    if (value == 'available') return 'Available';
    if (value == 'myDeliveries') return 'My Deliveries';
    return statusLabel(value);
  }
}
