import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/app_user_model.dart';
import '../../models/cart_item_model.dart';
import '../../screens/customer/order_confirmation_screen.dart';
import '../../services/cart_service.dart';
import '../../services/order_service.dart';
import '../../services/user_service.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_widget.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  late final Future<AppUserModel?> _profileFuture;
  String _paymentMethod = 'cashOnDelivery';
  bool _isPlacingOrder = false;

  @override
  void initState() {
    super.initState();
    _profileFuture = context.read<UserService>().getCurrentUserData();
    _profileFuture.then((user) {
      if (mounted && _phoneController.text.isEmpty) {
        _phoneController.text = user?.phone ?? '';
      }
    });
  }

  @override
  void dispose() {
    _addressController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _placeOrder({
    required AppUserModel userData,
    required List<CartItemModel> items,
  }) async {
    if (_isPlacingOrder) return;
    if (items.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Your cart is empty.')));
      return;
    }
    if (items.map((item) => item.storeId).toSet().length > 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please checkout products from one store at a time.'),
        ),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    if (_paymentMethod == 'onlinePayment') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Online payment will be available soon.')),
      );
      return;
    }

    setState(() => _isPlacingOrder = true);
    try {
      final order = await context.read<OrderService>().createOrder(
        customerId: userData.uid,
        customerName: userData.fullName,
        customerPhone: _phoneController.text.trim(),
        cartItems: items,
        deliveryAddress: _addressController.text.trim(),
        paymentMethod: _paymentMethod,
      );
      await context.read<CartService>().clearCart(userData.uid);

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OrderConfirmationScreen(orderId: order.orderId),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _isPlacingOrder = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authUser = FirebaseAuth.instance.currentUser;
    if (authUser == null) {
      return const Scaffold(
        body: ErrorStateWidget(errorMessage: 'Please log in to checkout.'),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: FutureBuilder<AppUserModel?>(
        future: _profileFuture,
        builder: (context, profileSnapshot) {
          if (profileSnapshot.connectionState == ConnectionState.waiting) {
            return const LoadingWidget(message: 'Loading checkout...');
          }
          if (profileSnapshot.hasError || profileSnapshot.data == null) {
            return const ErrorStateWidget(
              errorMessage: 'Failed to load checkout details.',
            );
          }

          final userData = profileSnapshot.data!;
          return StreamBuilder<List<CartItemModel>>(
            stream: context.read<CartService>().streamCartItems(authUser.uid),
            builder: (context, cartSnapshot) {
              if (cartSnapshot.connectionState == ConnectionState.waiting) {
                return const LoadingWidget(message: 'Loading cart...');
              }
              if (cartSnapshot.hasError) {
                return const ErrorStateWidget(
                  errorMessage: 'Failed to load cart.',
                );
              }

              final items = cartSnapshot.data ?? [];
              if (items.isEmpty) {
                return EmptyStateWidget(
                  imageAsset: 'assets/images/empty_cart.png',
                  title: 'Your cart is empty.',
                  subtitle: 'Add items before checkout.',
                  action: TextButton.icon(
                    icon: const Icon(Icons.shopping_bag_outlined),
                    label: const Text('Continue Shopping'),
                    onPressed: () => Navigator.pop(context),
                  ),
                );
              }

              final hasMultipleStores =
                  items.map((item) => item.storeId).toSet().length > 1;
              final subtotal = items.fold<double>(
                0,
                (sum, item) => sum + item.price * item.quantity,
              );
              const deliveryFee = 0.0;
              final total = subtotal + deliveryFee;

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (hasMultipleStores)
                        const _NoticeBanner(
                          icon: Icons.warning_amber_outlined,
                          message:
                              'Please checkout products from one store at a time.',
                        ),
                      _SectionTitle(title: 'Order Summary'),
                      const SizedBox(height: 8),
                      ...items.map((item) => _CheckoutItemTile(item: item)),
                      const SizedBox(height: 12),
                      _SummaryBox(
                        subtotal: subtotal,
                        deliveryFee: deliveryFee,
                        total: total,
                      ),
                      const SizedBox(height: 24),
                      _SectionTitle(title: 'Delivery Details'),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _addressController,
                        minLines: 2,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Delivery Address',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Delivery address is required.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Phone is required.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),
                      _SectionTitle(title: 'Payment Method'),
                      const SizedBox(height: 8),
                      RadioListTile<String>(
                        value: 'cashOnDelivery',
                        groupValue: _paymentMethod,
                        onChanged: _isPlacingOrder
                            ? null
                            : (value) =>
                                  setState(() => _paymentMethod = value!),
                        title: const Text('Cash on Delivery'),
                        secondary: const Icon(Icons.payments_outlined),
                      ),
                      RadioListTile<String>(
                        value: 'onlinePayment',
                        groupValue: _paymentMethod,
                        onChanged: _isPlacingOrder
                            ? null
                            : (value) =>
                                  setState(() => _paymentMethod = value!),
                        title: const Text('Online Payment'),
                        secondary: const Icon(Icons.credit_card_outlined),
                      ),
                      if (_paymentMethod == 'onlinePayment')
                        const _NoticeBanner(
                          icon: Icons.info_outline,
                          message: 'Online payment will be available soon.',
                        ),
                      const SizedBox(height: 24),
                      CustomButton(
                        text: 'Place Order',
                        isLoading: _isPlacingOrder,
                        onPressed: hasMultipleStores || _isPlacingOrder
                            ? null
                            : () =>
                                  _placeOrder(userData: userData, items: items),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _CheckoutItemTile extends StatelessWidget {
  final CartItemModel item;

  const _CheckoutItemTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: _ProductThumb(imageUrl: item.imageUrl),
      title: Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        'Size: ${item.selectedSize.isEmpty ? '-' : item.selectedSize}  Color: ${item.selectedColor.isEmpty ? '-' : item.selectedColor}',
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            'x${item.quantity}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          Text(Formatters.currency(item.price)),
        ],
      ),
    );
  }
}

class _ProductThumb extends StatelessWidget {
  final String imageUrl;

  const _ProductThumb({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 52,
        height: 52,
        child: imageUrl.trim().isEmpty
            ? const _ImageFallback()
            : Image.network(
                imageUrl.trim(),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const _ImageFallback(),
              ),
      ),
    );
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback();

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/placeholder_product.png',
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => const ColoredBox(
        color: Color(0xFFF0F0F0),
        child: Icon(Icons.inventory_2_outlined, color: Colors.grey),
      ),
    );
  }
}

class _SummaryBox extends StatelessWidget {
  final double subtotal;
  final double deliveryFee;
  final double total;

  const _SummaryBox({
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        children: [
          _SummaryRow(label: 'Subtotal', value: Formatters.currency(subtotal)),
          const SizedBox(height: 8),
          _SummaryRow(
            label: 'Delivery Fee',
            value: Formatters.currency(deliveryFee),
          ),
          const Divider(height: 24),
          _SummaryRow(
            label: 'Total',
            value: Formatters.currency(total),
            bold: true,
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = bold
        ? Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)
        : Theme.of(context).textTheme.bodyMedium;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text(value, style: style),
      ],
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  final IconData icon;
  final String message;

  const _NoticeBanner({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warning.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.warning.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.warning),
          const SizedBox(width: 8),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
    );
  }
}
