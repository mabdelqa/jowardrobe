import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import 'package:provider/provider.dart';

class SupportDashboardPlaceholder extends StatelessWidget {
  const SupportDashboardPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Support Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await context.read<AuthService>().signOut();
            },
          )
        ],
      ),
      body: const Center(
        child: Text('Support Dashboard Placeholder'),
      ),
    );
  }
}
