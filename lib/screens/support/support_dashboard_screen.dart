import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../models/support_request_model.dart';
import '../../services/auth_service.dart';
import '../../services/support_service.dart';
import '../../services/user_service.dart';
import '../../widgets/dashboard_stat_card.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_widget.dart';
import 'support_profile_screen.dart';
import 'support_reports_screen.dart';
import 'view_support_requests_screen.dart';

class SupportDashboardScreen extends StatelessWidget {
  const SupportDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: context.read<UserService>().getCurrentUserData(),
      builder: (context, userSnapshot) {
        if (userSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: LoadingWidget(message: 'Loading dashboard...'));
        }
        final user = userSnapshot.data;
        if (user == null || user.role != 'support') {
          return const Scaffold(
            body: ErrorStateWidget(errorMessage: 'Access denied.'),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Support Dashboard'),
            actions: [
              IconButton(
                icon: const Icon(Icons.logout),
                onPressed: () => context.read<AuthService>().signOut(),
              ),
            ],
          ),
          body: StreamBuilder<List<SupportRequestModel>>(
            stream: context.read<SupportService>().streamAllSupportRequests(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingWidget(message: 'Loading support requests...');
              }
              if (snapshot.hasError) {
                return const ErrorStateWidget(
                  errorMessage: 'Failed to load support requests.',
                );
              }

              final requests = snapshot.data ?? [];
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.15,
                    children: [
                      DashboardStatCard(
                        title: 'Open Requests',
                        value: _count(requests, 'open').toString(),
                        icon: Icons.mark_email_unread,
                        color: AppColors.warning,
                      ),
                      DashboardStatCard(
                        title: 'In Progress',
                        value: _count(requests, 'inProgress').toString(),
                        icon: Icons.pending_actions,
                        color: AppColors.info,
                      ),
                      DashboardStatCard(
                        title: 'Resolved',
                        value: _count(requests, 'resolved').toString(),
                        icon: Icons.check_circle_outline,
                        color: AppColors.success,
                      ),
                      DashboardStatCard(
                        title: 'Closed',
                        value: _count(requests, 'closed').toString(),
                        icon: Icons.archive_outlined,
                        color: Colors.grey,
                      ),
                      DashboardStatCard(
                        title: 'Total Requests',
                        value: requests.length.toString(),
                        icon: Icons.support_agent,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _NavCard(
                    title: 'View Requests',
                    subtitle: 'Search, filter, and manage support requests',
                    icon: Icons.list_alt,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ViewSupportRequestsScreen(),
                      ),
                    ),
                  ),
                  _NavCard(
                    title: 'Reports',
                    subtitle: 'View support request reports',
                    icon: Icons.bar_chart,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SupportReportsScreen(),
                      ),
                    ),
                  ),
                  _NavCard(
                    title: 'Profile',
                    subtitle: 'View support profile',
                    icon: Icons.person_outline,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SupportProfileScreen(),
                      ),
                    ),
                  ),
                  _NavCard(
                    title: 'Logout',
                    subtitle: 'Sign out of support dashboard',
                    icon: Icons.logout,
                    onTap: () => context.read<AuthService>().signOut(),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  int _count(List<SupportRequestModel> requests, String status) {
    return requests.where((request) => request.status == status).length;
  }
}

class _NavCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _NavCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
