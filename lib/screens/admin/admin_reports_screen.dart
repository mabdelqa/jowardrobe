import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/app_user_model.dart';
import '../../models/order_model.dart';
import '../../models/product_model.dart';
import '../../models/store_model.dart';
import '../../models/support_request_model.dart';
import '../../services/user_service.dart';
import '../../widgets/dashboard_stat_card.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_widget.dart';

class AdminReportsScreen extends StatelessWidget {
  const AdminReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: context.read<UserService>().getCurrentUserData(),
      builder: (context, userSnapshot) {
        if (userSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: LoadingWidget(message: 'Loading reports...'));
        }
        final user = userSnapshot.data;
        if (user == null || user.role != 'admin') {
          return const Scaffold(
            body: ErrorStateWidget(errorMessage: 'Access denied.'),
          );
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Admin Reports')),
          body: FutureBuilder<_AdminReportData>(
            future: _loadReportData(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingWidget(message: 'Loading report data...');
              }
              if (snapshot.hasError || snapshot.data == null) {
                return const ErrorStateWidget(
                  errorMessage: 'Failed to load reports.',
                );
              }

              final data = snapshot.data!;
              final delivered = data.orders
                  .where((order) => order.orderStatus == 'delivered')
                  .toList();
              final revenue = delivered.fold<double>(
                0,
                (sum, order) => sum + order.total,
              );

              return GridView.count(
                padding: const EdgeInsets.all(16),
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.05,
                children: [
                  DashboardStatCard(title: 'Total Users', value: data.users.length.toString(), icon: Icons.people, color: AppColors.info),
                  DashboardStatCard(title: 'Customers', value: data.users.where((u) => u.role == 'customer').length.toString(), icon: Icons.person, color: AppColors.primary),
                  DashboardStatCard(title: 'Store Owners', value: data.users.where((u) => u.role == 'storeOwner').length.toString(), icon: Icons.storefront, color: AppColors.secondary),
                  DashboardStatCard(title: 'Drivers', value: data.users.where((u) => u.role == 'driver').length.toString(), icon: Icons.delivery_dining, color: AppColors.warning),
                  DashboardStatCard(title: 'Support Staff', value: data.users.where((u) => u.role == 'support').length.toString(), icon: Icons.support_agent, color: Colors.purple),
                  DashboardStatCard(title: 'Total Stores', value: data.stores.length.toString(), icon: Icons.store, color: AppColors.info),
                  DashboardStatCard(title: 'Approved Stores', value: data.stores.where((s) => s.status == 'approved').length.toString(), icon: Icons.verified, color: AppColors.success),
                  DashboardStatCard(title: 'Pending Stores', value: data.stores.where((s) => s.status == 'pending').length.toString(), icon: Icons.pending, color: AppColors.warning),
                  DashboardStatCard(title: 'Rejected Stores', value: data.stores.where((s) => s.status == 'rejected').length.toString(), icon: Icons.cancel, color: AppColors.error),
                  DashboardStatCard(title: 'Total Products', value: data.products.length.toString(), icon: Icons.inventory_2, color: AppColors.primary),
                  DashboardStatCard(title: 'Total Orders', value: data.orders.length.toString(), icon: Icons.receipt_long, color: AppColors.info),
                  DashboardStatCard(title: 'Delivered Orders', value: delivered.length.toString(), icon: Icons.check_circle, color: AppColors.success),
                  DashboardStatCard(title: 'Cancelled Orders', value: data.orders.where((o) => o.orderStatus == 'cancelled').length.toString(), icon: Icons.cancel, color: AppColors.error),
                  DashboardStatCard(title: 'Total Revenue', value: Formatters.currency(revenue), icon: Icons.attach_money, color: AppColors.success),
                  DashboardStatCard(title: 'Open Support', value: data.supportRequests.where((r) => r.status == 'open').length.toString(), icon: Icons.mark_email_unread, color: AppColors.warning),
                  DashboardStatCard(title: 'Resolved Support', value: data.supportRequests.where((r) => r.status == 'resolved').length.toString(), icon: Icons.task_alt, color: AppColors.success),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Future<_AdminReportData> _loadReportData() async {
    final firestore = FirebaseFirestore.instance;
    final snapshots = await Future.wait([
      firestore.collection('users').get(),
      firestore.collection('stores').get(),
      firestore.collection('products').get(),
      firestore.collection('orders').get(),
      firestore.collection('supportRequests').get(),
    ]);

    return _AdminReportData(
      users: snapshots[0].docs.map((doc) => AppUserModel.fromFirestore(doc)).toList(),
      stores: snapshots[1].docs.map((doc) => StoreModel.fromFirestore(doc)).toList(),
      products: snapshots[2].docs.map((doc) => ProductModel.fromFirestore(doc)).toList(),
      orders: snapshots[3].docs.map((doc) => OrderModel.fromFirestore(doc)).toList(),
      supportRequests: snapshots[4].docs.map((doc) => SupportRequestModel.fromFirestore(doc)).toList(),
    );
  }
}

class _AdminReportData {
  final List<AppUserModel> users;
  final List<StoreModel> stores;
  final List<ProductModel> products;
  final List<OrderModel> orders;
  final List<SupportRequestModel> supportRequests;

  const _AdminReportData({
    required this.users,
    required this.stores,
    required this.products,
    required this.orders,
    required this.supportRequests,
  });
}
