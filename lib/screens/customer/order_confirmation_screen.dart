import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/order_model.dart';
import '../../screens/customer/customer_main_screen.dart';
import '../../screens/customer/order_tracking_screen.dart';
import '../../services/order_service.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_widget.dart';

class OrderConfirmationScreen extends StatelessWidget {
  final String orderId;

  const OrderConfirmationScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Placed'),
        automaticallyImplyLeading: false,
      ),
      body: FutureBuilder<OrderModel?>(
        future: context.read<OrderService>().getOrderById(orderId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingWidget(message: 'Loading order...');
          }
          if (snapshot.hasError || snapshot.data == null) {
            return const ErrorStateWidget(
              errorMessage: 'Failed to load order.',
            );
          }

          final order = snapshot.data!;
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 24),
                const CircleAvatar(
                  radius: 44,
                  backgroundColor: AppColors.success,
                  child: Icon(Icons.check, color: Colors.white, size: 48),
                ),
                const SizedBox(height: 24),
                Text(
                  'Thank you! Your order has been placed.',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                _InfoRow(label: 'Order Number', value: order.orderNumber),
                _InfoRow(
                  label: 'Total',
                  value: Formatters.currency(order.total),
                ),
                _InfoRow(
                  label: 'Payment',
                  value: _paymentLabel(order.paymentMethod),
                ),
                _InfoRow(
                  label: 'Status',
                  value: _statusLabel(order.orderStatus),
                ),
                const Spacer(),
                CustomButton(
                  text: 'Track Order',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            OrderTrackingScreen(orderId: order.orderId),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                CustomButton(
                  text: 'Continue Shopping',
                  isOutlined: true,
                  onPressed: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CustomerMainScreen(),
                      ),
                      (route) => false,
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[700])),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

String _paymentLabel(String value) {
  if (value == 'cashOnDelivery') return 'Cash on Delivery';
  if (value == 'onlinePayment') return 'Online Payment';
  return value;
}

String _statusLabel(String value) {
  switch (value) {
    case 'readyForDelivery':
      return 'Ready for Delivery';
    case 'outForDelivery':
      return 'Out for Delivery';
    default:
      return value.isEmpty
          ? '-'
          : '${value[0].toUpperCase()}${value.substring(1)}';
  }
}
