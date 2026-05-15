import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/order_model.dart';
import '../../models/product_model.dart';
import '../../services/order_service.dart';
import '../../services/product_service.dart';
import '../../services/user_service.dart';
import '../../widgets/dashboard_stat_card.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_widget.dart';

class SalesReportScreen extends StatelessWidget {
  const SalesReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: context.read<UserService>().getCurrentUserData(),
      builder: (context, userSnapshot) {
        if (userSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: LoadingWidget(message: 'Loading reports...'));
        }
        final user = userSnapshot.data;
        if (user == null || user.role != 'storeOwner') {
          return const Scaffold(
            body: ErrorStateWidget(errorMessage: 'Access denied.'),
          );
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Sales Reports')),
          body: StreamBuilder<List<ProductModel>>(
            stream: context.read<ProductService>().streamProductsByOwner(user.uid),
            builder: (context, productSnapshot) {
              return StreamBuilder<List<OrderModel>>(
                stream: context.read<OrderService>().streamStoreOrders(user.uid),
                builder: (context, orderSnapshot) {
                  if (productSnapshot.connectionState == ConnectionState.waiting ||
                      orderSnapshot.connectionState == ConnectionState.waiting) {
                    return const LoadingWidget(message: 'Loading report data...');
                  }
                  if (productSnapshot.hasError || orderSnapshot.hasError) {
                    return const ErrorStateWidget(
                      errorMessage: 'Failed to load reports.',
                    );
                  }

                  final products = (productSnapshot.data ?? [])
                      .where((product) => product.status != 'deleted')
                      .toList();
                  final orders = orderSnapshot.data ?? [];
                  final delivered = orders
                      .where((order) => order.orderStatus == 'delivered')
                      .toList();
                  final revenue = delivered.fold<double>(
                    0,
                    (sum, order) => sum + order.total,
                  );
                  final averageOrderValue =
                      delivered.isEmpty ? 0.0 : revenue / delivered.length;

                  return GridView.count(
                    padding: const EdgeInsets.all(16),
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.08,
                    children: [
                      DashboardStatCard(title: 'Total Products', value: products.length.toString(), icon: Icons.inventory_2, color: AppColors.primary),
                      DashboardStatCard(title: 'Active Products', value: products.where((p) => p.status == 'active').length.toString(), icon: Icons.check_circle, color: AppColors.success),
                      DashboardStatCard(title: 'Total Orders', value: orders.length.toString(), icon: Icons.receipt_long, color: AppColors.info),
                      DashboardStatCard(title: 'Pending Orders', value: orders.where((o) => o.orderStatus == 'pending').length.toString(), icon: Icons.hourglass_empty, color: AppColors.warning),
                      DashboardStatCard(title: 'Delivered Orders', value: delivered.length.toString(), icon: Icons.local_shipping, color: AppColors.success),
                      DashboardStatCard(title: 'Cancelled Orders', value: orders.where((o) => o.orderStatus == 'cancelled').length.toString(), icon: Icons.cancel, color: AppColors.error),
                      DashboardStatCard(title: 'Revenue', value: Formatters.currency(revenue), icon: Icons.attach_money, color: AppColors.success),
                      DashboardStatCard(title: 'Avg Order Value', value: Formatters.currency(averageOrderValue), icon: Icons.payments, color: AppColors.secondary),
                      DashboardStatCard(title: 'Low Stock', value: products.where((p) => p.stock > 0 && p.stock <= 5).length.toString(), icon: Icons.warning_amber, color: AppColors.warning),
                      DashboardStatCard(title: 'Out of Stock', value: products.where((p) => p.stock == 0).length.toString(), icon: Icons.remove_shopping_cart, color: AppColors.error),
                    ],
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}
