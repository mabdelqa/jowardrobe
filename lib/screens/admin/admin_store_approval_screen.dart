import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/store_service.dart';
import '../../services/user_service.dart';
import '../../models/store_model.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../core/constants/app_colors.dart';

class AdminStoreApprovalScreen extends StatefulWidget {
  const AdminStoreApprovalScreen({super.key});

  @override
  State<AdminStoreApprovalScreen> createState() => _AdminStoreApprovalScreenState();
}

class _AdminStoreApprovalScreenState extends State<AdminStoreApprovalScreen> {
  bool _isCheckingAccess = true;
  bool _isAdminVerified = false;
  String _statusFilter = 'pending';

  @override
  void initState() {
    super.initState();
    _verifyAccess();
  }

  Future<void> _verifyAccess() async {
    final userService = context.read<UserService>();
    final currentUser = await userService.getCurrentUserData();
    if (mounted) {
      setState(() {
        _isAdminVerified = currentUser?.role == 'admin';
        _isCheckingAccess = false;
      });
    }
  }

  Future<void> _approveStore(StoreModel store) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Approve Store'),
        content: Text('Approve "${store.storeName}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Approve')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await context.read<StoreService>().approveStore(store.storeId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Store approved successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to approve store: $e')),
      );
    }
  }

  Future<void> _rejectStore(StoreModel store) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject Store'),
        content: Text('Reject "${store.storeName}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await context.read<StoreService>().rejectStore(store.storeId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Store rejected.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to reject store: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingAccess) {
      return const Scaffold(body: LoadingWidget(message: 'Verifying access...'));
    }
    if (!_isAdminVerified) {
      return Scaffold(
        appBar: AppBar(title: const Text('Store Approvals')),
        body: const ErrorStateWidget(errorMessage: 'Access denied.'),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Store Approvals')),
      body: Column(
        children: [
          // Filter bar
          Container(
            color: Theme.of(context).colorScheme.surface,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Text('Filter: ', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _statusFilter,
                    decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                    items: const [
                      DropdownMenuItem(value: 'pending', child: Text('Pending')),
                      DropdownMenuItem(value: 'approved', child: Text('Approved')),
                      DropdownMenuItem(value: 'rejected', child: Text('Rejected')),
                      DropdownMenuItem(value: 'all', child: Text('All Stores')),
                    ],
                    onChanged: (val) => setState(() => _statusFilter = val ?? 'pending'),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<StoreModel>>(
              stream: context.watch<StoreService>().streamAllStores(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingWidget(message: 'Loading stores...');
                }
                if (snapshot.hasError) {
                  return const ErrorStateWidget(errorMessage: 'Failed to load store requests.');
                }

                final allStores = snapshot.data ?? [];
                final stores = _statusFilter == 'all'
                    ? allStores
                    : allStores.where((s) => s.status == _statusFilter).toList();

                if (stores.isEmpty) {
                  return EmptyStateWidget(
                    imageAsset: 'assets/images/placeholder_store.png',
                    title: _statusFilter == 'pending'
                        ? 'No pending store requests.'
                        : 'No stores found.',
                    subtitle: 'Check back later.',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: stores.length,
                  itemBuilder: (context, index) => _buildStoreCard(stores[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoreCard(StoreModel store) {
    Color badgeColor;
    switch (store.status) {
      case 'approved':
        badgeColor = AppColors.success;
        break;
      case 'rejected':
        badgeColor = AppColors.error;
        break;
      default:
        badgeColor = AppColors.warning;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                // Logo
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                  backgroundImage: store.logoUrl != null && store.logoUrl!.isNotEmpty
                      ? NetworkImage(store.logoUrl!)
                      : null,
                  child: store.logoUrl == null || store.logoUrl!.isEmpty
                      ? const Icon(Icons.store, size: 28)
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(store.storeName,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Chip(
                        label: Text(store.status.toUpperCase(),
                            style: const TextStyle(fontSize: 10, color: Colors.white)),
                        backgroundColor: badgeColor,
                        padding: EdgeInsets.zero,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Banner
            if (store.bannerUrl != null && store.bannerUrl!.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  store.bannerUrl!,
                  height: 100,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            const SizedBox(height: 8),
            _infoRow(Icons.person_outline, 'Owner ID: ${store.ownerId}'),
            _infoRow(Icons.location_on_outlined, store.location),
            _infoRow(Icons.phone_outlined, store.phone),
            if (store.description.isNotEmpty)
              _infoRow(Icons.description_outlined, store.description),
            // Action buttons for pending only
            if (store.status == 'pending') ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Approve'),
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                      onPressed: () => _approveStore(store),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('Reject'),
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                      onPressed: () => _rejectStore(store),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Colors.grey),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
        ],
      ),
    );
  }
}
