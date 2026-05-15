import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/app_user_model.dart';
import '../../models/order_model.dart';
import '../../services/auth_service.dart';
import '../../services/order_service.dart';
import '../../services/user_service.dart';
import '../../widgets/dashboard_stat_card.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_widget.dart';
import 'assigned_orders_screen.dart';
import 'delivery_details_screen.dart';

class DriverDashboardScreen extends StatefulWidget {
  const DriverDashboardScreen({super.key});

  @override
  State<DriverDashboardScreen> createState() => _DriverDashboardScreenState();
}

class _DriverDashboardScreenState extends State<DriverDashboardScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final titles = ['Driver Dashboard', 'Assigned Orders', 'Profile'];
    return Scaffold(
      appBar: AppBar(title: Text(titles[_currentIndex])),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _DriverDashboardTab(
            onViewAll: () => setState(() => _currentIndex = 1),
          ),
          const AssignedOrdersScreen(embedded: true),
          const _DriverProfileTab(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment_outlined),
            activeIcon: Icon(Icons.assignment),
            label: 'Assigned Orders',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _DriverDashboardTab extends StatelessWidget {
  final VoidCallback onViewAll;

  const _DriverDashboardTab({required this.onViewAll});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const ErrorStateWidget(
        errorMessage: 'Please log in to view assigned deliveries.',
      );
    }

    return StreamBuilder<List<OrderModel>>(
      stream: context.read<OrderService>().streamAvailableDeliveries(),
      builder: (context, availableSnapshot) {
        if (availableSnapshot.connectionState == ConnectionState.waiting) {
          return const LoadingWidget(message: 'Loading deliveries...');
        }
        if (availableSnapshot.hasError) {
          return const ErrorStateWidget(
            errorMessage: 'Failed to load assigned deliveries.',
          );
        }

        final availableOrders = availableSnapshot.data ?? [];

        return StreamBuilder<List<OrderModel>>(
          stream: context.read<OrderService>().streamDriverOrders(user.uid),
          builder: (context, mySnapshot) {
            if (mySnapshot.connectionState == ConnectionState.waiting) {
              return const LoadingWidget(message: 'Loading deliveries...');
            }
            if (mySnapshot.hasError) {
              return const ErrorStateWidget(
                errorMessage: 'Failed to load assigned deliveries.',
              );
            }

            final myOrders = (mySnapshot.data ?? [])
                .where(
                  (order) =>
                      order.orderStatus == 'assignedToDriver' ||
                      order.orderStatus == 'outForDelivery' ||
                      order.orderStatus == 'delivered',
                )
                .toList();
            final assignedOrders = myOrders.length;
            final assignedToDriver = myOrders
                .where((order) => order.orderStatus == 'assignedToDriver')
                .length;
            final outForDelivery = myOrders
                .where((order) => order.orderStatus == 'outForDelivery')
                .length;
            final deliveredOrders = myOrders
                .where((order) => order.orderStatus == 'delivered')
                .length;
            final recentMyOrders = myOrders.take(5).toList();

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.2,
                  children: [
                    DashboardStatCard(
                      title: 'Available Deliveries',
                      value: availableOrders.length.toString(),
                      icon: Icons.local_shipping_outlined,
                      color: AppColors.secondary,
                    ),
                    DashboardStatCard(
                      title: 'My Deliveries',
                      value: assignedOrders.toString(),
                      icon: Icons.assignment,
                      color: AppColors.primary,
                    ),
                    DashboardStatCard(
                      title: 'Assigned to Me',
                      value: assignedToDriver.toString(),
                      icon: Icons.assignment_turned_in,
                      color: AppColors.info,
                    ),
                    DashboardStatCard(
                      title: 'Out for Delivery',
                      value: outForDelivery.toString(),
                      icon: Icons.delivery_dining,
                      color: AppColors.accent,
                    ),
                    DashboardStatCard(
                      title: 'Delivered Orders',
                      value: deliveredOrders.toString(),
                      icon: Icons.check_circle,
                      color: AppColors.success,
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Text(
                  'Available Deliveries',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                if (availableOrders.isEmpty)
                  const EmptyStateWidget(
                    imageAsset: 'assets/images/empty_orders.png',
                    title: 'No available deliveries.',
                  )
                else
                  ...availableOrders
                      .take(5)
                      .map((order) => AvailableDeliveryCard(order: order)),
                const SizedBox(height: 28),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'My Deliveries',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton(
                      onPressed: onViewAll,
                      child: const Text('View All'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (recentMyOrders.isEmpty)
                  const EmptyStateWidget(
                    imageAsset: 'assets/images/empty_orders.png',
                    title: 'No assigned deliveries.',
                  )
                else
                  ...recentMyOrders.map(
                    (order) => DriverOrderCard(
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
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class _DriverProfileTab extends StatelessWidget {
  const _DriverProfileTab();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppUserModel?>(
      future: context.read<UserService>().getCurrentUserData(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingWidget(message: 'Loading profile...');
        }
        if (snapshot.hasError || snapshot.data == null) {
          return const ErrorStateWidget(
            errorMessage: 'Failed to load profile.',
          );
        }

        final user = snapshot.data!;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const CircleAvatar(radius: 42, child: Icon(Icons.person, size: 42)),
            const SizedBox(height: 16),
            Text(
              user.fullName,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            Text(
              user.email,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            _ProfileTile(
              icon: Icons.phone_outlined,
              label: 'Phone',
              value: user.phone,
            ),
            _ProfileTile(
              icon: Icons.badge_outlined,
              label: 'Role',
              value: user.role,
            ),
            const Divider(height: 32),
            ListTile(
              leading: const Icon(Icons.logout, color: AppColors.error),
              title: const Text(
                'Logout',
                style: TextStyle(color: AppColors.error),
              ),
              onTap: () async => await context.read<AuthService>().signOut(),
            ),
          ],
        );
      },
    );
  }
}

class _ProfileTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ProfileTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value.isEmpty ? '-' : value),
    );
  }
}

class AvailableDeliveryCard extends StatelessWidget {
  final OrderModel order;

  const AvailableDeliveryCard({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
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
                        'Store: ${order.storeId}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                DriverStatusBadge(status: order.orderStatus),
              ],
            ),
            const SizedBox(height: 12),
            _InfoLine(
              icon: Icons.location_on_outlined,
              text: order.deliveryAddress,
            ),
            const SizedBox(height: 6),
            _InfoLine(
              icon: Icons.payments_outlined,
              text: paymentLabel(order.paymentMethod),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  Formatters.currency(order.total),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                DeliveryDetailsScreen(orderId: order.orderId),
                          ),
                        );
                      },
                      icon: const Icon(Icons.open_in_new, size: 18),
                      label: const Text('Details'),
                    ),
                    _AcceptDeliveryButton(orderId: order.orderId),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AcceptDeliveryButton extends StatefulWidget {
  final String orderId;

  const _AcceptDeliveryButton({required this.orderId});

  @override
  State<_AcceptDeliveryButton> createState() => _AcceptDeliveryButtonState();
}

class _AcceptDeliveryButtonState extends State<_AcceptDeliveryButton> {
  bool _isAccepting = false;

  Future<void> _acceptDelivery() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _isAccepting) return;

    setState(() => _isAccepting = true);
    try {
      await context.read<OrderService>().acceptDelivery(
        orderId: widget.orderId,
        driverId: user.uid,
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

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: _isAccepting ? null : _acceptDelivery,
      icon: _isAccepting
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.check_circle_outline, size: 18),
      label: const Text('Accept'),
    );
  }
}

class DriverOrderCard extends StatelessWidget {
  final OrderModel order;
  final VoidCallback onOpen;

  const DriverOrderCard({super.key, required this.order, required this.onOpen});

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
                  DriverStatusBadge(status: order.orderStatus),
                ],
              ),
              const SizedBox(height: 12),
              _InfoLine(icon: Icons.person_outline, text: order.customerName),
              const SizedBox(height: 6),
              _InfoLine(
                icon: Icons.location_on_outlined,
                text: order.deliveryAddress,
              ),
              const SizedBox(height: 6),
              _InfoLine(
                icon: Icons.payments_outlined,
                text: paymentLabel(order.paymentMethod),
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
          child: Text(
            text.isEmpty ? '-' : text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class DriverStatusBadge extends StatelessWidget {
  final String status;

  const DriverStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final color = driverStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        statusLabel(status),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

Color driverStatusColor(String status) {
  switch (status) {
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

String paymentLabel(String value) {
  if (value == 'cashOnDelivery') return 'Cash on Delivery';
  if (value == 'onlinePayment') return 'Online Payment';
  return statusLabel(value);
}

String statusLabel(String value) {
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
