import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'services/auth_service.dart';
import 'services/user_service.dart';
import 'services/store_service.dart';
import 'services/category_service.dart';
import 'services/product_service.dart';
import 'services/cart_service.dart';
import 'services/favorite_service.dart';
import 'services/order_service.dart';
import 'services/support_service.dart';
import 'services/review_service.dart';
import 'services/discount_service.dart';
import 'core/theme/app_theme.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthService>(create: (_) => AuthService()),
        Provider<UserService>(create: (_) => UserService()),
        Provider<StoreService>(create: (_) => StoreService()),
        Provider<CategoryService>(create: (_) => CategoryService()),
        Provider<ProductService>(create: (_) => ProductService()),
        Provider<CartService>(create: (_) => CartService()),
        Provider<FavoriteService>(create: (_) => FavoriteService()),
        Provider<OrderService>(create: (_) => OrderService()),
        Provider<SupportService>(create: (_) => SupportService()),
        Provider<ReviewService>(create: (_) => ReviewService()),
        Provider<DiscountService>(create: (_) => DiscountService()),
      ],
      child: MaterialApp(
        title: 'JoWardrobe',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        home: const SplashScreen(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
