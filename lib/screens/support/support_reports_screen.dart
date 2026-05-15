import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../models/support_request_model.dart';
import '../../services/support_service.dart';
import '../../services/user_service.dart';
import '../../widgets/dashboard_stat_card.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_widget.dart';

class SupportReportsScreen extends StatelessWidget {
  const SupportReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: context.read<UserService>().getCurrentUserData(),
      builder: (context, userSnapshot) {
        if (userSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: LoadingWidget(message: 'Loading reports...'));
        }
        final user = userSnapshot.data;
        final allowed =
            user != null && (user.role == 'support' || user.role == 'admin');
        if (!allowed) {
          return const Scaffold(
            body: ErrorStateWidget(errorMessage: 'Access denied.'),
          );
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Support Reports')),
          body: StreamBuilder<List<SupportRequestModel>>(
            stream: context.read<SupportService>().streamAllSupportRequests(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingWidget(message: 'Loading support reports...');
              }
              if (snapshot.hasError) {
                return const ErrorStateWidget(
                  errorMessage: 'Failed to load support reports.',
                );
              }

              final requests = snapshot.data ?? [];
              return GridView.count(
                padding: const EdgeInsets.all(16),
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.05,
                children: [
                  DashboardStatCard(title: 'Total Requests', value: requests.length.toString(), icon: Icons.support_agent, color: AppColors.primary),
                  DashboardStatCard(title: 'Open Requests', value: _countStatus(requests, 'open').toString(), icon: Icons.mark_email_unread, color: AppColors.warning),
                  DashboardStatCard(title: 'In Progress', value: _countStatus(requests, 'inProgress').toString(), icon: Icons.pending_actions, color: AppColors.info),
                  DashboardStatCard(title: 'Resolved', value: _countStatus(requests, 'resolved').toString(), icon: Icons.task_alt, color: AppColors.success),
                  DashboardStatCard(title: 'Closed', value: _countStatus(requests, 'closed').toString(), icon: Icons.archive, color: Colors.grey),
                  ...SupportService.categories.map(
                    (category) => DashboardStatCard(
                      title: category,
                      value: requests.where((r) => r.category == category).length.toString(),
                      icon: Icons.category_outlined,
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  int _countStatus(List<SupportRequestModel> requests, String status) {
    return requests.where((request) => request.status == status).length;
  }
}
