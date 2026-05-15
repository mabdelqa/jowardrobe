import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../models/app_user_model.dart';
import '../../models/support_request_model.dart';
import '../../services/support_service.dart';
import '../../services/user_service.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_widget.dart';

class SupportRequestManagementScreen extends StatefulWidget {
  final String requestId;

  const SupportRequestManagementScreen({super.key, required this.requestId});

  @override
  State<SupportRequestManagementScreen> createState() =>
      _SupportRequestManagementScreenState();
}

class _SupportRequestManagementScreenState
    extends State<SupportRequestManagementScreen> {
  final _responseController = TextEditingController();
  String _selectedStatus = 'open';
  bool _hasInitializedForm = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _responseController.dispose();
    super.dispose();
  }

  Future<void> _save(AppUserModel user) async {
    setState(() => _isSaving = true);
    try {
      await context.read<SupportService>().updateSupportRequest(
            requestId: widget.requestId,
            status: _selectedStatus,
            response: _responseController.text,
            supportUserId: user.uid,
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Support request updated.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppUserModel?>(
      future: context.read<UserService>().getCurrentUserData(),
      builder: (context, userSnapshot) {
        if (userSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: LoadingWidget(message: 'Checking access...'));
        }

        final user = userSnapshot.data;
        final allowed = user != null &&
            (user.role == 'support' || user.role == 'admin');
        if (!allowed) {
          return const Scaffold(
            body: ErrorStateWidget(errorMessage: 'Access denied.'),
          );
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Manage Support Request')),
          body: StreamBuilder<SupportRequestModel?>(
            stream: context
                .read<SupportService>()
                .streamSupportRequestById(widget.requestId),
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
                return const ErrorStateWidget(
                  errorMessage: 'Support request not found.',
                );
              }

              if (!_hasInitializedForm) {
                _responseController.text = request.supportResponse;
                _selectedStatus = SupportService.statuses.contains(request.status)
                    ? request.status
                    : 'open';
                _hasInitializedForm = true;
              }

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _InfoTile(label: 'User', value: request.userName),
                  _InfoTile(label: 'Email', value: request.userEmail),
                  _InfoTile(label: 'Category', value: request.category),
                  if (request.orderId != null)
                    _InfoTile(label: 'Order', value: request.orderId!),
                  _InfoTile(label: 'Status', value: request.status),
                  _InfoTile(
                    label: 'Created',
                    value: Formatters.date(request.createdDate),
                  ),
                  _InfoTile(
                    label: 'Updated',
                    value: Formatters.date(request.updatedDate),
                  ),
                  const SizedBox(height: 12),
                  _TextSection(title: 'Message', text: request.message),
                  const SizedBox(height: 16),
                  _TextSection(
                    title: 'Current Response',
                    text: request.supportResponse.trim().isEmpty
                        ? 'No response yet.'
                        : request.supportResponse,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: _responseController,
                    label: 'Response',
                    maxLines: 5,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedStatus,
                    decoration: const InputDecoration(
                      labelText: 'Status',
                      border: OutlineInputBorder(),
                    ),
                    items: SupportService.statuses
                        .map(
                          (status) => DropdownMenuItem(
                            value: status,
                            child: Text(status),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedStatus = value);
                      }
                    },
                  ),
                  const SizedBox(height: 24),
                  CustomButton(
                    text: 'Save',
                    isLoading: _isSaving,
                    onPressed: () => _save(user),
                  ),
                ],
              );
            },
          ),
        );
      },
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
      subtitle: Text(value.isEmpty ? '-' : value),
    );
  }
}

class _TextSection extends StatelessWidget {
  final String title;
  final String text;

  const _TextSection({required this.title, required this.text});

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
