import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../models/support_request_model.dart';
import '../../services/auth_service.dart';
import '../../services/support_service.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_widget.dart';

class SupportDetailsScreen extends StatelessWidget {
  final String requestId;

  const SupportDetailsScreen({super.key, required this.requestId});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().currentUser;

    if (user == null) {
      return const Scaffold(
        body: ErrorStateWidget(errorMessage: 'Not logged in.'),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Support Request')),
      body: StreamBuilder<SupportRequestModel?>(
        stream: context.read<SupportService>().streamSupportRequestById(requestId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingWidget(message: 'Loading request...');
          }
          if (snapshot.hasError) {
            return const ErrorStateWidget(
              errorMessage: 'Failed to load support request.',
            );
          }

          final request = snapshot.data;
          if (request == null) {
            return const ErrorStateWidget(errorMessage: 'Support request not found.');
          }
          if (request.userId != user.uid) {
            return const ErrorStateWidget(errorMessage: 'Access denied.');
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _InfoTile(label: 'Category', value: request.category),
              _InfoTile(label: 'Status', value: request.status),
              if (request.orderId != null)
                _InfoTile(label: 'Order', value: request.orderId!),
              _InfoTile(
                label: 'Created',
                value: Formatters.date(request.createdDate),
              ),
              _InfoTile(
                label: 'Updated',
                value: Formatters.date(request.updatedDate),
              ),
              const SizedBox(height: 16),
              _Section(title: 'Message', text: request.message),
              const SizedBox(height: 16),
              _Section(
                title: 'Support Response',
                text: request.supportResponse.trim().isEmpty
                    ? 'No response yet.'
                    : request.supportResponse,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;

  const _InfoTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(value),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final String text;

  const _Section({required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(text),
          ],
        ),
      ),
    );
  }
}
