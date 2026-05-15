import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_assets.dart';
import '../../services/auth_service.dart';
import '../../services/user_service.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_widget.dart';

class SupportProfileScreen extends StatelessWidget {
  const SupportProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: FutureBuilder(
        future: context.read<UserService>().getCurrentUserData(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingWidget(message: 'Loading profile...');
          }
          if (snapshot.hasError || snapshot.data == null) {
            return const ErrorStateWidget(errorMessage: 'Failed to load profile.');
          }

          final user = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              CircleAvatar(
                radius: 44,
                backgroundImage: const AssetImage(AppAssets.placeholderProfile),
                onBackgroundImageError: (_, __) {},
                child: const Icon(Icons.support_agent, size: 40),
              ),
              const SizedBox(height: 24),
              _InfoTile(label: 'Full Name', value: user.fullName),
              _InfoTile(label: 'Email', value: user.email),
              _InfoTile(label: 'Phone', value: user.phone),
              _InfoTile(label: 'Role', value: user.role),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title: const Text('Logout', style: TextStyle(color: Colors.red)),
                onTap: () => context.read<AuthService>().signOut(),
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
      subtitle: Text(value.isEmpty ? '-' : value),
    );
  }
}
