import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import 'package:provider/provider.dart';

class DriverDashboardPlaceholder extends StatelessWidget {
  const DriverDashboardPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Driver Dashboard'),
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
        child: Text('Driver Dashboard Placeholder'),
      ),
    );
  }
}
