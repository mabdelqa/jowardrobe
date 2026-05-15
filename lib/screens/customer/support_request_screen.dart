import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_user_model.dart';
import '../../models/order_model.dart';
import '../../services/order_service.dart';
import '../../services/support_service.dart';
import '../../services/user_service.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_widget.dart';
import 'support_history_screen.dart';

class SupportRequestScreen extends StatefulWidget {
  const SupportRequestScreen({super.key});

  @override
  State<SupportRequestScreen> createState() => _SupportRequestScreenState();
}

class _SupportRequestScreenState extends State<SupportRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _messageController = TextEditingController();

  AppUserModel? _user;
  List<OrderModel> _orders = [];
  String? _selectedOrderId;
  String _selectedCategory = SupportService.categories.first;
  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final userService = context.read<UserService>();
      final orderService = context.read<OrderService>();
      final user = await userService.getCurrentUserData();
      if (user == null) throw 'User data not found.';

      final orders = await orderService.getCustomerOrders(user.uid);
      if (mounted) {
        setState(() {
          _user = user;
          _orders = orders;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _user == null) return;

    setState(() => _isSubmitting = true);
    try {
      await context.read<SupportService>().createSupportRequest(
            userId: _user!.uid,
            userName: _user!.fullName,
            userEmail: _user!.email,
            orderId: _selectedOrderId,
            category: _selectedCategory,
            message: _messageController.text,
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Support request submitted successfully.')),
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const SupportHistoryScreen()),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: LoadingWidget(message: 'Loading support...'));
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Support')),
        body: ErrorStateWidget(
          errorMessage: 'Failed to load support form.',
          onRetry: () {
            setState(() {
              _isLoading = true;
              _error = null;
            });
            _loadData();
          },
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Support')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String?>(
              initialValue: _selectedOrderId,
              decoration: const InputDecoration(
                labelText: 'Related Order',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('No related order'),
                ),
                ..._orders.map(
                  (order) => DropdownMenuItem<String?>(
                    value: order.orderId,
                    child: Text(order.orderNumber.isEmpty
                        ? order.orderId
                        : order.orderNumber),
                  ),
                ),
              ],
              onChanged: (value) => setState(() => _selectedOrderId = value),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _selectedCategory,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: SupportService.categories
                  .map(
                    (category) => DropdownMenuItem(
                      value: category,
                      child: Text(category),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _selectedCategory = value);
              },
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _messageController,
              label: 'Message',
              hintText: 'Tell us how we can help',
              maxLines: 5,
              validator: (value) {
                final message = value?.trim() ?? '';
                if (message.isEmpty) return 'Message is required';
                if (message.length < 10) {
                  return 'Message must be at least 10 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            CustomButton(
              text: 'Submit Request',
              isLoading: _isSubmitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
