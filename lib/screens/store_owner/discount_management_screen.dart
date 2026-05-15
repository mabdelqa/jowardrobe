import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/category_model.dart';
import '../../models/discount_model.dart';
import '../../models/product_model.dart';
import '../../services/category_service.dart';
import '../../services/discount_service.dart';
import '../../services/product_service.dart';
import '../../services/store_service.dart';
import '../../services/user_service.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_widget.dart';

class DiscountManagementScreen extends StatefulWidget {
  const DiscountManagementScreen({super.key});

  @override
  State<DiscountManagementScreen> createState() =>
      _DiscountManagementScreenState();
}

class _DiscountManagementScreenState extends State<DiscountManagementScreen> {
  String? _ownerId;
  String? _storeId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAccess();
  }

  Future<void> _loadAccess() async {
    final user = await context.read<UserService>().getCurrentUserData();
    if (user == null || user.role != 'storeOwner') {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    final store = await context.read<StoreService>().getStoreByOwnerId(user.uid);
    if (mounted) {
      setState(() {
        _ownerId = user.uid;
        _storeId = store?.storeId;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: LoadingWidget(message: 'Loading discounts...'));
    }
    if (_ownerId == null || _storeId == null) {
      return const Scaffold(
        body: ErrorStateWidget(errorMessage: 'Access denied.'),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Discounts')),
      body: StreamBuilder<List<DiscountModel>>(
        stream: context.read<DiscountService>().streamStoreDiscounts(_ownerId!),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingWidget(message: 'Loading discounts...');
          }
          if (snapshot.hasError) {
            return const ErrorStateWidget(
              errorMessage: 'Failed to load discounts.',
            );
          }

          final discounts = snapshot.data ?? [];
          if (discounts.isEmpty) {
            return EmptyStateWidget(
              imageAsset: AppAssets.emptyProducts,
              title: 'No discounts yet.',
              subtitle: 'Create your first store discount.',
              action: ElevatedButton.icon(
                onPressed: _openCreateDiscount,
                icon: const Icon(Icons.add),
                label: const Text('Create Discount'),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: discounts.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              return _DiscountCard(discount: discounts[index]);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openCreateDiscount,
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _openCreateDiscount() async {
    final products = await context.read<ProductService>().getProductsByOwner(
          _ownerId!,
        );
    final categories = await context.read<CategoryService>().getActiveCategories();
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => _CreateDiscountDialog(
        storeId: _storeId!,
        ownerId: _ownerId!,
        products: products.where((product) => product.status != 'deleted').toList(),
        categories: categories,
      ),
    );
  }
}

class _DiscountCard extends StatelessWidget {
  final DiscountModel discount;

  const _DiscountCard({required this.discount});

  @override
  Widget build(BuildContext context) {
    final target = discount.category != null
        ? 'Category: ${discount.category}'
        : '${discount.productIds.length} product${discount.productIds.length == 1 ? '' : 's'}';

    return Card(
      child: ListTile(
        title: Text(
          discount.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${discount.percentage.toStringAsFixed(0)}% off • $target\n${Formatters.date(discount.start)} - ${Formatters.date(discount.end)}',
        ),
        isThreeLine: true,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Chip(
              label: Text(discount.isActive ? 'Active' : 'Inactive'),
              backgroundColor: discount.isActive
                  ? AppColors.success.withOpacity(0.16)
                  : Colors.grey.withOpacity(0.16),
            ),
            TextButton(
              onPressed: () {
                final service = context.read<DiscountService>();
                if (discount.isActive) {
                  service.deactivateDiscount(discount.discountId);
                } else {
                  service.activateDiscount(discount.discountId);
                }
              },
              child: Text(discount.isActive ? 'Deactivate' : 'Activate'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateDiscountDialog extends StatefulWidget {
  final String storeId;
  final String ownerId;
  final List<ProductModel> products;
  final List<CategoryModel> categories;

  const _CreateDiscountDialog({
    required this.storeId,
    required this.ownerId,
    required this.products,
    required this.categories,
  });

  @override
  State<_CreateDiscountDialog> createState() => _CreateDiscountDialogState();
}

class _CreateDiscountDialogState extends State<_CreateDiscountDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _percentageController = TextEditingController();
  final Set<String> _selectedProductIds = {};
  String _targetType = 'category';
  String? _selectedCategory;
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 7));
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.categories.isNotEmpty) {
      _selectedCategory = widget.categories.first.name;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _percentageController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      await context.read<DiscountService>().createDiscount(
            storeId: widget.storeId,
            ownerId: widget.ownerId,
            title: _titleController.text,
            percentage: double.tryParse(_percentageController.text.trim()) ?? 0,
            productIds:
                _targetType == 'products' ? _selectedProductIds.toList() : [],
            category: _targetType == 'category' ? _selectedCategory : null,
            startDate: _startDate,
            endDate: _endDate,
          );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickDate({required bool isStart}) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: isStart ? _startDate : _endDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (selected == null) return;
    setState(() {
      if (isStart) {
        _startDate = selected;
      } else {
        _endDate = selected;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create Discount'),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomTextField(
                  controller: _titleController,
                  label: 'Title',
                  validator: (value) =>
                      value == null || value.trim().isEmpty ? 'Title required' : null,
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: _percentageController,
                  label: 'Percentage',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (value) {
                    final percentage = double.tryParse(value?.trim() ?? '');
                    if (percentage == null || percentage <= 0 || percentage > 100) {
                      return 'Enter 1-100';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'category', label: Text('Category')),
                    ButtonSegment(value: 'products', label: Text('Products')),
                  ],
                  selected: {_targetType},
                  onSelectionChanged: (value) {
                    setState(() => _targetType = value.first);
                  },
                ),
                const SizedBox(height: 12),
                if (_targetType == 'category')
                  DropdownButtonFormField<String>(
                    initialValue: _selectedCategory,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      border: OutlineInputBorder(),
                    ),
                    items: widget.categories
                        .map(
                          (category) => DropdownMenuItem(
                            value: category.name,
                            child: Text(category.name, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => _selectedCategory = value),
                    validator: (value) =>
                        value == null || value.isEmpty ? 'Category required' : null,
                  )
                else
                  _ProductMultiSelect(
                    products: widget.products,
                    selectedProductIds: _selectedProductIds,
                    onChanged: () => setState(() {}),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickDate(isStart: true),
                        icon: const Icon(Icons.calendar_today),
                        label: Text(Formatters.date(_startDate)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickDate(isStart: false),
                        icon: const Icon(Icons.event),
                        label: Text(Formatters.date(_endDate)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        CustomButton(
          text: 'Save',
          isLoading: _isSaving,
          onPressed: _save,
        ),
      ],
    );
  }
}

class _ProductMultiSelect extends StatelessWidget {
  final List<ProductModel> products;
  final Set<String> selectedProductIds;
  final VoidCallback onChanged;

  const _ProductMultiSelect({
    required this.products,
    required this.selectedProductIds,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return const Text('No products available.');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: Text('Products', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 180,
          child: ListView(
            children: products.map((product) {
              final selected = selectedProductIds.contains(product.productId);
              return CheckboxListTile(
                value: selected,
                title: Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                dense: true,
                onChanged: (value) {
                  if (value == true) {
                    selectedProductIds.add(product.productId);
                  } else {
                    selectedProductIds.remove(product.productId);
                  }
                  onChanged();
                },
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}
