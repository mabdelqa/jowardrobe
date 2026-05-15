import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/user_service.dart';
import '../../services/store_service.dart';
import '../../models/app_user_model.dart';
import '../../models/store_model.dart';
import '../../widgets/dashboard_stat_card.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../core/constants/app_colors.dart';
import 'admin_user_management_screen.dart';
import '../admin/admin_store_approval_screen.dart';
import '../admin/admin_category_management_screen.dart';
import '../admin/admin_reports_screen.dart';
import '../support/view_support_requests_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userService = context.read<UserService>();
    final storeService = context.read<StoreService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async => await context.read<AuthService>().signOut(),
          )
        ],
      ),
      body: StreamBuilder<List<AppUserModel>>(
        stream: userService.streamAllUsers(),
        builder: (context, userSnapshot) {
          if (userSnapshot.connectionState == ConnectionState.waiting) {
            return const LoadingWidget(message: 'Loading dashboard data...');
          }
          if (userSnapshot.hasError) {
            return const ErrorStateWidget(errorMessage: 'Failed to load user data.');
          }

          final users = userSnapshot.data ?? [];
          final totalUsers = users.length;
          final customers = users.where((u) => u.role == 'customer').length;
          final storeOwners = users.where((u) => u.role == 'storeOwner').length;
          final admins = users.where((u) => u.role == 'admin').length;
          final drivers = users.where((u) => u.role == 'driver').length;
          final support = users.where((u) => u.role == 'support').length;
          final otherRequests = users.where((u) => u.requestedRole == 'other').length;

          return StreamBuilder<List<StoreModel>>(
            stream: storeService.streamAllStores(),
            builder: (context, storeSnapshot) {
              final stores = storeSnapshot.data ?? [];
              final totalStores = stores.length;
              final pendingStores = stores.where((s) => s.status == 'pending').length;
              final approvedStores = stores.where((s) => s.status == 'approved').length;
              final rejectedStores = stores.where((s) => s.status == 'rejected').length;

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // --- User Stats ---
                    Text(
                      'Users Overview',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 1.2,
                      children: [
                        DashboardStatCard(title: 'Total Users', value: totalUsers.toString(), icon: Icons.people, color: AppColors.info),
                        DashboardStatCard(title: 'Customers', value: customers.toString(), icon: Icons.person, color: AppColors.primary),
                        DashboardStatCard(title: 'Store Owners', value: storeOwners.toString(), icon: Icons.storefront, color: AppColors.secondary),
                        DashboardStatCard(title: 'Drivers', value: drivers.toString(), icon: Icons.delivery_dining, color: AppColors.warning),
                        DashboardStatCard(title: 'Admins', value: admins.toString(), icon: Icons.admin_panel_settings, color: AppColors.accent),
                        DashboardStatCard(title: 'Support', value: support.toString(), icon: Icons.support_agent, color: Colors.purple),
                        DashboardStatCard(title: 'Other Requests', value: otherRequests.toString(), icon: Icons.pending_actions, color: AppColors.error),
                      ],
                    ),

                    const SizedBox(height: 32),

                    // --- Store Stats ---
                    Text(
                      'Stores Overview',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 1.2,
                      children: [
                        DashboardStatCard(title: 'Total Stores', value: totalStores.toString(), icon: Icons.store, color: AppColors.info),
                        DashboardStatCard(title: 'Pending Stores', value: pendingStores.toString(), icon: Icons.hourglass_empty, color: AppColors.warning),
                        DashboardStatCard(title: 'Approved Stores', value: approvedStores.toString(), icon: Icons.verified, color: AppColors.success),
                        DashboardStatCard(title: 'Rejected Stores', value: rejectedStores.toString(), icon: Icons.cancel, color: AppColors.error),
                      ],
                    ),

                    const SizedBox(height: 32),

                    // --- Quick Actions ---
                    Text(
                      'Quick Actions',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    _navCard(context, 'User Management', Icons.manage_accounts, 'Manage roles, permissions, and status',
                        () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminUserManagementScreen()))),
                    _navCard(context, 'Store Approvals', Icons.storefront, 'Review and approve store registrations',
                        () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminStoreApprovalScreen()))),
                    _navCard(context, 'Category Management', Icons.category, 'Add and manage product categories',
                        () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminCategoryManagementScreen()))),
                    _navCard(context, 'Reports', Icons.bar_chart, 'View platform reports and revenue',
                        () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminReportsScreen()))),
                    _navCard(context, 'Support Management', Icons.support_agent, 'View and manage customer support requests',
                        () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ViewSupportRequestsScreen()))),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _navCard(BuildContext context, String title, IconData icon, String subtitle, VoidCallback onTap) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}
