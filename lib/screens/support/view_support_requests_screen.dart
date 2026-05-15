import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/app_user_model.dart';
import '../../models/support_request_model.dart';
import '../../services/support_service.dart';
import '../../services/user_service.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_widget.dart';
import 'support_request_management_screen.dart';

class ViewSupportRequestsScreen extends StatefulWidget {
  const ViewSupportRequestsScreen({super.key});

  @override
  State<ViewSupportRequestsScreen> createState() =>
      _ViewSupportRequestsScreenState();
}

class _ViewSupportRequestsScreenState extends State<ViewSupportRequestsScreen> {
  String _statusFilter = 'all';
  String _categoryFilter = 'all';
  String _searchQuery = '';
  late final Future<AppUserModel?> _currentUserFuture;
  late final Stream<List<SupportRequestModel>> _supportRequestsStream;

  @override
  void initState() {
    super.initState();
    _currentUserFuture = context.read<UserService>().getCurrentUserData();
    _supportRequestsStream =
        context.read<SupportService>().streamAllSupportRequests();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _currentUserFuture,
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
          appBar: AppBar(title: const Text('Support Requests')),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(
                      style: const TextStyle(color: AppColors.textPrimary),
                      cursorColor: AppColors.primary,
                      decoration: const InputDecoration(
                        labelText: 'Search requests',
                        labelStyle: TextStyle(color: AppColors.textSecondary),
                        hintText: 'Name, email, message, request ID, category',
                        hintStyle: TextStyle(color: AppColors.textSecondary),
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                      ),
                      onChanged: (value) {
                        setState(() => _searchQuery = value);
                      },
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final statusDropdown = _buildStatusDropdown();
                        final categoryDropdown = _buildCategoryDropdown();
                        final isSmall = constraints.maxWidth < 420;

                        if (isSmall) {
                          return Column(
                            children: [
                              SizedBox(
                                width: double.infinity,
                                child: statusDropdown,
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: categoryDropdown,
                              ),
                            ],
                          );
                        }

                        return Row(
                          children: [
                            Expanded(child: statusDropdown),
                            const SizedBox(width: 12),
                            Expanded(child: categoryDropdown),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: StreamBuilder<List<SupportRequestModel>>(
                  stream: _supportRequestsStream,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const LoadingWidget(message: 'Loading requests...');
                    }
                    if (snapshot.hasError) {
                      return const ErrorStateWidget(
                        errorMessage: 'Failed to load support requests.',
                      );
                    }

                    final requests = _filter(snapshot.data ?? []);
                    if (requests.isEmpty) {
                      return const EmptyStateWidget(
                        imageAsset: 'assets/images/empty_support.png',
                        title: 'No support requests found.',
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      itemCount: requests.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        return _RequestCard(request: requests[index]);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<SupportRequestModel> _filter(List<SupportRequestModel> requests) {
    final query = _searchQuery.trim().toLowerCase();
    return requests.where((request) {
      final matchesStatus =
          _statusFilter == 'all' || request.status == _statusFilter;
      final matchesCategory =
          _categoryFilter == 'all' || request.category == _categoryFilter;
      final haystack = [
        request.userName,
        request.userEmail,
        request.message,
        request.requestId,
        request.category,
      ].join(' ').toLowerCase();
      final matchesSearch = query.isEmpty || haystack.contains(query);
      return matchesStatus && matchesCategory && matchesSearch;
    }).toList();
  }

  Widget _buildStatusDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _statusFilter,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Status',
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
      items: [
        _dropdownItem('all', 'All'),
        ...SupportService.statuses.map((status) => _dropdownItem(status, status)),
      ],
      selectedItemBuilder: (context) => [
        _selectedDropdownText('All'),
        ...SupportService.statuses.map(_selectedDropdownText),
      ],
      onChanged: (value) {
        if (value != null) {
          setState(() => _statusFilter = value);
        }
      },
    );
  }

  Widget _buildCategoryDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _categoryFilter,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Category',
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
      items: [
        _dropdownItem('all', 'All'),
        ...SupportService.categories.map(
          (category) => _dropdownItem(category, category),
        ),
      ],
      selectedItemBuilder: (context) => [
        _selectedDropdownText('All'),
        ...SupportService.categories.map(_selectedDropdownText),
      ],
      onChanged: (value) {
        if (value != null) {
          setState(() => _categoryFilter = value);
        }
      },
    );
  }

  DropdownMenuItem<String> _dropdownItem(String value, String label) {
    return DropdownMenuItem<String>(
      value: value,
      child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }

  Widget _selectedDropdownText(String label) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final SupportRequestModel request;

  const _RequestCard({required this.request});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    request.userName.isEmpty ? request.userEmail : request.userName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                _StatusBadge(status: request.status),
              ],
            ),
            const SizedBox(height: 4),
            Text(request.userEmail, style: TextStyle(color: Colors.grey[700])),
            const SizedBox(height: 8),
            Text(request.category, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(request.message, maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 8),
            Text(Formatters.date(request.createdDate)),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SupportRequestManagementScreen(
                      requestId: request.requestId,
                    ),
                  ),
                ),
                icon: const Icon(Icons.open_in_new),
                label: const Text('Open Details'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'open' => Colors.orange,
      'inProgress' => Colors.blue,
      'resolved' => Colors.green,
      'closed' => Colors.grey,
      _ => Colors.grey,
    };

    return Chip(
      label: Text(status, style: const TextStyle(fontSize: 11)),
      backgroundColor: color.withOpacity(0.16),
      side: BorderSide(color: color.withOpacity(0.4)),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}
