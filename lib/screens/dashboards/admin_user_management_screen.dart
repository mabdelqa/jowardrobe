import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/user_service.dart';
import '../../models/app_user_model.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/custom_text_field.dart';
import '../../core/constants/app_colors.dart';

class AdminUserManagementScreen extends StatefulWidget {
  const AdminUserManagementScreen({super.key});

  @override
  State<AdminUserManagementScreen> createState() => _AdminUserManagementScreenState();
}

class _AdminUserManagementScreenState extends State<AdminUserManagementScreen> {
  String _searchQuery = '';
  String _roleFilter = 'all';
  String _requestedRoleFilter = 'all';

  bool _isAdminVerified = false;
  bool _isCheckingAccess = true;

  @override
  void initState() {
    super.initState();
    _verifyAccess();
  }

  Future<void> _verifyAccess() async {
    final userService = context.read<UserService>();
    final currentUserData = await userService.getCurrentUserData();

    if (mounted) {
      if (currentUserData != null && currentUserData.role == 'admin') {
        setState(() {
          _isAdminVerified = true;
          _isCheckingAccess = false;
        });
      } else {
        setState(() {
          _isAdminVerified = false;
          _isCheckingAccess = false;
        });
      }
    }
  }

  Future<void> _updateRole(AppUserModel user, String newRole) async {
    final userService = context.read<UserService>();
    final currentUserUid = FirebaseAuth.instance.currentUser?.uid;

    if (user.uid == currentUserUid && newRole != 'admin') {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Warning'),
          content: const Text('You are changing your own admin role. You may lose admin access. Are you sure?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Yes, Demote Me'),
            ),
          ],
        ),
      );
      if (confirm != true) return;
    } else {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Confirm Role Change'),
          content: Text('Change role for ${user.fullName} to $newRole?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirm')),
          ],
        ),
      );
      if (confirm != true) return;
    }

    try {
      await userService.updateUserRole(user.uid, newRole);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Role updated successfully')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to update role: $e')));
    }
  }

  Future<void> _updateStatus(AppUserModel user, String newStatus) async {
    final userService = context.read<UserService>();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Status Change'),
        content: Text('Change status for ${user.fullName} to $newStatus?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirm')),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await userService.updateUserStatus(user.uid, newStatus);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Status updated successfully')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to update status: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingAccess) {
      return const Scaffold(body: LoadingWidget(message: 'Verifying access...'));
    }

    if (!_isAdminVerified) {
      return Scaffold(
        appBar: AppBar(title: const Text('User Management')),
        body: const ErrorStateWidget(errorMessage: 'Access denied.'),
      );
    }

    final userService = context.watch<UserService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('User Management'),
      ),
      body: Column(
        children: [
          _buildFilters(),
          Expanded(
            child: StreamBuilder<List<AppUserModel>>(
              stream: userService.streamAllUsers(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingWidget(message: 'Loading users...');
                }
                if (snapshot.hasError) {
                  return const ErrorStateWidget(errorMessage: 'Failed to load users.');
                }

                final users = snapshot.data ?? [];

                final filteredUsers = users.where((u) {
                  final matchesSearch = u.fullName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                      u.email.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                      u.phone.contains(_searchQuery);
                  final matchesRole = _roleFilter == 'all' || u.role == _roleFilter;
                  final matchesReqRole = _requestedRoleFilter == 'all' || u.requestedRole == _requestedRoleFilter;
                  return matchesSearch && matchesRole && matchesReqRole;
                }).toList();

                if (filteredUsers.isEmpty) {
                  return const EmptyStateWidget(
                    imageAsset: 'assets/images/empty_support.png',
                    title: 'No users found',
                    subtitle: 'No users match your filters',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredUsers.length,
                  itemBuilder: (context, index) {
                    final user = filteredUsers[index];
                    return _buildUserCard(user);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Theme.of(context).colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CustomTextField(
            label: 'Search by Name, Email or Phone',
            prefixIcon: const Icon(Icons.search),
            onChanged: (val) => setState(() => _searchQuery = val),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final roleDropdown = _buildRoleFilterDropdown();
              final requestedRoleDropdown = _buildRequestedRoleFilterDropdown();
              if (constraints.maxWidth < 420) {
                return Column(
                  children: [
                    roleDropdown,
                    const SizedBox(height: 12),
                    requestedRoleDropdown,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: roleDropdown),
                  const SizedBox(width: 12),
                  Expanded(child: requestedRoleDropdown),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRoleFilterDropdown() {
    return DropdownButtonFormField<String>(
      decoration: const InputDecoration(
        labelText: 'Role',
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      initialValue: _roleFilter,
      isExpanded: true,
      items: const [
        DropdownMenuItem(value: 'all', child: Text('All Roles', overflow: TextOverflow.ellipsis)),
        DropdownMenuItem(value: 'customer', child: Text('Customer', overflow: TextOverflow.ellipsis)),
        DropdownMenuItem(value: 'storeOwner', child: Text('Store Owner', overflow: TextOverflow.ellipsis)),
        DropdownMenuItem(value: 'admin', child: Text('Admin', overflow: TextOverflow.ellipsis)),
        DropdownMenuItem(value: 'driver', child: Text('Driver', overflow: TextOverflow.ellipsis)),
        DropdownMenuItem(value: 'support', child: Text('Support', overflow: TextOverflow.ellipsis)),
      ],
      onChanged: (val) => setState(() => _roleFilter = val ?? 'all'),
    );
  }

  Widget _buildRequestedRoleFilterDropdown() {
    return DropdownButtonFormField<String>(
      decoration: const InputDecoration(
        labelText: 'Requested Role',
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      initialValue: _requestedRoleFilter,
      isExpanded: true,
      items: const [
        DropdownMenuItem(value: 'all', child: Text('All', overflow: TextOverflow.ellipsis)),
        DropdownMenuItem(value: 'customer', child: Text('Customer', overflow: TextOverflow.ellipsis)),
        DropdownMenuItem(value: 'storeOwner', child: Text('Store Owner', overflow: TextOverflow.ellipsis)),
        DropdownMenuItem(value: 'driver', child: Text('Driver', overflow: TextOverflow.ellipsis)),
        DropdownMenuItem(value: 'other', child: Text('Other', overflow: TextOverflow.ellipsis)),
      ],
      onChanged: (val) => setState(() => _requestedRoleFilter = val ?? 'all'),
    );
  }

  Widget _buildUserCard(AppUserModel user) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(user.fullName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                if (user.status == 'deactivated')
                  const Chip(label: Text('Deactivated', style: TextStyle(fontSize: 10, color: Colors.white)), backgroundColor: AppColors.error),
                if (user.requestedRole == 'other') ...[
                  const SizedBox(width: 4),
                  const Chip(label: Text('Needs Admin Review', style: TextStyle(fontSize: 10, color: Colors.white)), backgroundColor: AppColors.warning),
                ]
              ],
            ),
            const SizedBox(height: 8),
            Text('Email: ${user.email}', style: Theme.of(context).textTheme.bodySmall),
            Text('Phone: ${user.phone}', style: Theme.of(context).textTheme.bodySmall),
            if (user.storeId != null)
              Text('Store ID: ${user.storeId}', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    decoration: const InputDecoration(labelText: 'Change Role', contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                    initialValue: user.role,
                    items: const [
                      DropdownMenuItem(value: 'customer', child: Text('Customer')),
                      DropdownMenuItem(value: 'storeOwner', child: Text('Store Owner')),
                      DropdownMenuItem(value: 'admin', child: Text('Admin')),
                      DropdownMenuItem(value: 'driver', child: Text('Driver')),
                      DropdownMenuItem(value: 'support', child: Text('Support')),
                    ],
                    onChanged: (val) {
                      if (val != null && val != user.role) {
                        _updateRole(user, val);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    decoration: const InputDecoration(labelText: 'Status', contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                    initialValue: user.status,
                    items: const [
                      DropdownMenuItem(value: 'active', child: Text('Active')),
                      DropdownMenuItem(value: 'deactivated', child: Text('Deactivated')),
                    ],
                    onChanged: (val) {
                      if (val != null && val != user.status) {
                        _updateStatus(user, val);
                      }
                    },
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}
