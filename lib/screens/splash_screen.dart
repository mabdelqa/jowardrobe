import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/app_user_model.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';
import '../core/constants/app_assets.dart';
import '../widgets/loading_widget.dart';
import 'auth/login_screen.dart';
import 'customer/customer_main_screen.dart';
import 'dashboards/store_owner_dashboard_screen.dart';
import 'dashboards/admin_dashboard_screen.dart';
import 'driver/driver_dashboard_screen.dart';
import 'support/support_dashboard_screen.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final userService = context.watch<UserService>();

    return StreamBuilder<User?>(
      stream: authService.user,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.active) {
          User? user = snapshot.data;
          if (user == null) {
            return const LoginScreen();
          } else {
            return FutureBuilder<AppUserModel?>(
              future: userService.getUserById(user.uid),
              builder: (context, userSnapshot) {
                if (userSnapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                    body: LoadingWidget(message: 'Loading your dashboard...'),
                  );
                }

                final appUser = userSnapshot.data;
                if (appUser == null) {
                  return _AccessBlockedScreen(
                    message: 'User profile not found. Please contact support.',
                    onLogout: () => authService.signOut(),
                  );
                }
                if (appUser.status == 'deactivated') {
                  return _AccessBlockedScreen(
                    message:
                        'Your account has been deactivated. Please contact support.',
                    onLogout: () => authService.signOut(),
                  );
                }

                switch (appUser.role) {
                  case 'storeOwner':
                    return const StoreOwnerDashboardScreen();
                  case 'admin':
                    return const AdminDashboardScreen();
                  case 'driver':
                    return const DriverDashboardScreen();
                  case 'support':
                    return const SupportDashboardScreen();
                  case 'customer':
                  default:
                    return const CustomerMainScreen();
                }
              },
            );
          }
        }

        return Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  AppAssets.appLogo,
                  width: 150,
                  height: 150,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.shopping_bag,
                    size: 100,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 32),
                const LoadingWidget(),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AccessBlockedScreen extends StatelessWidget {
  final String message;
  final VoidCallback onLogout;

  const _AccessBlockedScreen({
    required this.message,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.block, size: 72, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                message,
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: onLogout,
                icon: const Icon(Icons.logout),
                label: const Text('Logout'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
