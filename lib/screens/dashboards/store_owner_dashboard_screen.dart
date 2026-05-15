import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/user_service.dart';
import '../../services/store_service.dart';
import '../../models/store_model.dart';
import '../../models/order_model.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/dashboard_stat_card.dart';
import '../../core/constants/app_colors.dart';
import '../store_owner/store_registration_screen.dart';
import '../store_owner/product_management_screen.dart';
import '../store_owner/inventory_management_screen.dart';
import '../store_owner/store_orders_screen.dart';
import '../store_owner/discount_management_screen.dart';
import '../store_owner/sales_report_screen.dart';
import '../../services/product_service.dart';
import '../../services/order_service.dart';
import '../../models/product_model.dart';

class StoreOwnerDashboardScreen extends StatefulWidget {
  const StoreOwnerDashboardScreen({super.key});

  @override
  State<StoreOwnerDashboardScreen> createState() =>
      _StoreOwnerDashboardScreenState();
}

class _StoreOwnerDashboardScreenState extends State<StoreOwnerDashboardScreen> {
  bool _isCheckingAccess = true;
  bool _isStoreOwnerVerified = false;
  String? _currentUserUid;

  @override
  void initState() {
    super.initState();
    _verifyAccess();
  }

  Future<void> _verifyAccess() async {
    final userService = context.read<UserService>();
    final currentUserData = await userService.getCurrentUserData();

    if (mounted) {
      if (currentUserData != null && currentUserData.role == 'storeOwner') {
        setState(() {
          _isStoreOwnerVerified = true;
          _isCheckingAccess = false;
          _currentUserUid = currentUserData.uid;
        });
      } else {
        setState(() {
          _isStoreOwnerVerified = false;
          _isCheckingAccess = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingAccess) {
      return const Scaffold(
        body: LoadingWidget(message: 'Verifying access...'),
      );
    }

    if (!_isStoreOwnerVerified || _currentUserUid == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Store Owner Dashboard'),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () async =>
                  await context.read<AuthService>().signOut(),
            ),
          ],
        ),
        body: const ErrorStateWidget(errorMessage: 'Access denied.'),
      );
    }

    final storeService = context.watch<StoreService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Store Owner Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async => await context.read<AuthService>().signOut(),
          ),
        ],
      ),
      body: StreamBuilder<StoreModel?>(
        stream: storeService.streamStoreByOwnerId(_currentUserUid!),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingWidget(message: 'Loading store data...');
          }
          if (snapshot.hasError) {
            return const ErrorStateWidget(
              errorMessage: 'Failed to load store information.',
            );
          }

          final store = snapshot.data;

          // CASE 1: No store registered
          if (store == null) {
            return EmptyStateWidget(
              imageAsset: 'assets/images/placeholder_store.png',
              title: 'Store Owner Dashboard',
              subtitle: 'You have not registered your store yet.',
              buttonText: 'Register Your Store',
              onButtonPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const StoreRegistrationScreen(),
                  ),
                );
              },
            );
          }

          // CASE 3: Rejected
          if (store.status == 'rejected') {
            return EmptyStateWidget(
              imageAsset: 'assets/images/placeholder_store.png',
              title: store.storeName,
              subtitle:
                  'Status: Rejected\nYour store registration was rejected. Please update your store information and resubmit.',
              buttonText: 'Edit / Resubmit Store',
              onButtonPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        StoreRegistrationScreen(existingStore: store),
                  ),
                );
              },
            );
          }

          // CASE 2: Pending
          if (store.status == 'pending' || !store.isApproved) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.hourglass_empty,
                      size: 80,
                      color: AppColors.warning,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      store.storeName,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    const Chip(
                      label: Text('Pending Approval'),
                      backgroundColor: AppColors.warning,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Your store registration is pending admin approval.',
                      style: Theme.of(context).textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: () {
                        // View info button (just edit screen for now)
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                StoreRegistrationScreen(existingStore: store),
                          ),
                        );
                      },
                      child: const Text('View / Edit Store Information'),
                    ),
                  ],
                ),
              ),
            );
          }

          // CASE 4: Approved
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerHighest,
                      backgroundImage: store.logoUrl != null
                          ? NetworkImage(store.logoUrl!)
                          : null,
                      child: store.logoUrl == null
                          ? const Icon(Icons.store, size: 30)
                          : null,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            store.storeName,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const Chip(
                            label: Text(
                              'Active',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.white,
                              ),
                            ),
                            backgroundColor: AppColors.success,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'Store Overview',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                StreamBuilder<List<ProductModel>>(
                  stream: context.read<ProductService>().streamProductsByOwner(
                    _currentUserUid!,
                  ),
                  builder: (context, productSnapshot) {
                    return StreamBuilder<List<OrderModel>>(
                      stream: context.read<OrderService>().streamStoreOrders(
                        _currentUserUid!,
                      ),
                      builder: (context, orderSnapshot) {
                        if (productSnapshot.hasError ||
                            orderSnapshot.hasError) {
                          return const ErrorStateWidget(
                            errorMessage: 'Failed to load dashboard stats.',
                          );
                        }

                        int totalProducts = 0;
                        int totalOrders = 0;
                        int pendingOrders = 0;
                        int acceptedPreparingOrders = 0;
                        int readyForDeliveryOrders = 0;
                        int deliveredOrders = 0;
                        double revenue = 0.0;

                        if (productSnapshot.hasData) {
                          final products = productSnapshot.data!
                              .where((p) => p.status != 'deleted')
                              .toList();
                          totalProducts = products.length;
                        }

                        if (orderSnapshot.hasData) {
                          final orders = orderSnapshot.data!;
                          totalOrders = orders.length;
                          pendingOrders = orders
                              .where((o) => o.orderStatus == 'pending')
                              .length;
                          acceptedPreparingOrders = orders
                              .where(
                                (o) =>
                                    o.orderStatus == 'accepted' ||
                                    o.orderStatus == 'preparing',
                              )
                              .length;
                          readyForDeliveryOrders = orders
                              .where((o) => o.orderStatus == 'readyForDelivery')
                              .length;
                          final delivered = orders
                              .where((o) => o.orderStatus == 'delivered')
                              .toList();
                          deliveredOrders = delivered.length;
                          revenue = delivered.fold<double>(
                            0,
                            (total, order) => total + order.total,
                          );
                        }

                        return GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: 1.2,
                          children: [
                            DashboardStatCard(
                              title: 'Total Products',
                              value: totalProducts.toString(),
                              icon: Icons.inventory_2,
                              color: AppColors.primary,
                            ),
                            DashboardStatCard(
                              title: 'Total Orders',
                              value: totalOrders.toString(),
                              icon: Icons.receipt_long,
                              color: AppColors.info,
                            ),
                            DashboardStatCard(
                              title: 'Pending Orders',
                              value: pendingOrders.toString(),
                              icon: Icons.hourglass_empty,
                              color: AppColors.warning,
                            ),
                            DashboardStatCard(
                              title: 'Accepted / Preparing',
                              value: acceptedPreparingOrders.toString(),
                              icon: Icons.restaurant_menu,
                              color: AppColors.info,
                            ),
                            DashboardStatCard(
                              title: 'Ready for Delivery',
                              value: readyForDeliveryOrders.toString(),
                              icon: Icons.local_shipping_outlined,
                              color: AppColors.secondary,
                            ),
                            DashboardStatCard(
                              title: 'Delivered Orders',
                              value: deliveredOrders.toString(),
                              icon: Icons.check_circle,
                              color: AppColors.success,
                            ),
                            DashboardStatCard(
                              title: 'Revenue',
                              value: _formatRevenue(revenue),
                              icon: Icons.attach_money,
                              color: AppColors.success,
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 32),
                Text(
                  'Management',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                _buildMenuCard(
                  context,
                  'Dashboard',
                  Icons.dashboard_outlined,
                  'View your store overview',
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('You are already on the dashboard.'),
                      ),
                    );
                  },
                ),
                _buildMenuCard(
                  context,
                  'Products',
                  Icons.inventory,
                  'Manage your store items',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ProductManagementScreen(),
                      ),
                    );
                  },
                ),
                _buildMenuCard(
                  context,
                  'Inventory',
                  Icons.list_alt,
                  'Manage stock levels',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const InventoryManagementScreen(),
                      ),
                    );
                  },
                ),
                _buildMenuCard(
                  context,
                  'Orders',
                  Icons.receipt_long,
                  'Manage incoming orders',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const StoreOrdersScreen(),
                      ),
                    );
                  },
                ),
                _buildMenuCard(
                  context,
                  'Discounts',
                  Icons.local_offer_outlined,
                  'Create and manage discounts',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const DiscountManagementScreen(),
                      ),
                    );
                  },
                ),
                _buildMenuCard(
                  context,
                  'Reports',
                  Icons.bar_chart,
                  'View sales data',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SalesReportScreen(),
                      ),
                    );
                  },
                ),
                _buildMenuCard(
                  context,
                  'Logout',
                  Icons.logout,
                  'Sign out of your account',
                  onTap: () async {
                    await context.read<AuthService>().signOut();
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMenuCard(
    BuildContext context,
    String title,
    IconData icon,
    String subtitle, {
    VoidCallback? onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap:
            onTap ??
            () {
              // Placeholder for future implementation
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('$title screen not implemented yet.')),
              );
            },
      ),
    );
  }

  String _formatRevenue(double revenue) {
    if (revenue >= 1000000) return '${(revenue / 1000000).toStringAsFixed(1)}M';
    if (revenue >= 1000) return '${(revenue / 1000).toStringAsFixed(1)}K';
    return revenue.toStringAsFixed(2);
  }
}
