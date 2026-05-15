import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_assets.dart';
import '../../core/utils/formatters.dart';
import '../../models/support_request_model.dart';
import '../../services/auth_service.dart';
import '../../services/support_service.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_widget.dart';
import 'support_details_screen.dart';

class SupportHistoryScreen extends StatelessWidget {
  const SupportHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().currentUser;

    if (user == null) {
      return const Scaffold(
        body: ErrorStateWidget(errorMessage: 'Not logged in.'),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Support History')),
      body: StreamBuilder<List<SupportRequestModel>>(
        stream: context
            .read<SupportService>()
            .streamUserSupportRequests(user.uid),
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
          if (requests.isEmpty) {
            return const EmptyStateWidget(
              imageAsset: AppAssets.emptySupport,
              title: 'No support requests yet.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: requests.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final request = requests[index];
              return _SupportHistoryCard(request: request);
            },
          );
        },
      ),
    );
  }
}

class _SupportHistoryCard extends StatelessWidget {
  final SupportRequestModel request;

  const _SupportHistoryCard({required this.request});

  @override
  Widget build(BuildContext context) {
    final response = request.supportResponse.trim();

    return Card(
      child: ListTile(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SupportDetailsScreen(requestId: request.requestId),
            ),
          );
        },
        title: Row(
          children: [
            Expanded(
              child: Text(
                '${request.category} #${_shortId(request.requestId)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            _StatusBadge(status: request.status),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                request.message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (response.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'Response: $response',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 4),
              Text(Formatters.date(request.createdDate)),
              if (request.orderId != null) Text('Order: ${request.orderId}'),
            ],
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }

  String _shortId(String id) => id.length <= 8 ? id : id.substring(0, 8);
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(status, style: const TextStyle(fontSize: 11)),
      backgroundColor: _statusColor(status).withOpacity(0.16),
      side: BorderSide(color: _statusColor(status).withOpacity(0.4)),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'open':
        return Colors.orange;
      case 'inProgress':
        return Colors.blue;
      case 'resolved':
        return Colors.green;
      case 'closed':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }
}
