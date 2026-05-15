import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/category_service.dart';
import '../../services/user_service.dart';
import '../../models/category_model.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/custom_text_field.dart';
import '../../core/constants/app_colors.dart';

class AdminCategoryManagementScreen extends StatefulWidget {
  const AdminCategoryManagementScreen({super.key});

  @override
  State<AdminCategoryManagementScreen> createState() => _AdminCategoryManagementScreenState();
}

class _AdminCategoryManagementScreenState extends State<AdminCategoryManagementScreen> {
  bool _isCheckingAccess = true;
  bool _isAdminVerified = false;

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
      if (_isAdminVerified) {
        context.read<CategoryService>().seedDefaultCategories();
      }
    }
  }

  void _openAddEditDialog({CategoryModel? existing}) {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final imageUrlController = TextEditingController(text: existing?.imageUrl ?? '');
    final localAssetController = TextEditingController(text: existing?.localAssetName ?? '');
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add Category' : 'Edit Category'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomTextField(
                  controller: nameController,
                  label: 'Category Name *',
                  validator: (val) =>
                      (val == null || val.trim().isEmpty) ? 'Name is required' : null,
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: imageUrlController,
                  label: 'Image URL (Optional)',
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: localAssetController,
                  label: 'Local Asset Name (Optional)',
                  hint: 'e.g. cat_tshirts.png',
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx);
              final categoryService = context.read<CategoryService>();
              try {
                if (existing == null) {
                  await categoryService.addCategory(
                    name: nameController.text.trim(),
                    imageUrl: imageUrlController.text.trim().isEmpty
                        ? null
                        : imageUrlController.text.trim(),
                    localAssetName: localAssetController.text.trim().isEmpty
                        ? null
                        : localAssetController.text.trim(),
                  );
                } else {
                  await categoryService.updateCategory(existing.copyWith(
                    name: nameController.text.trim(),
                    nameLowercase: nameController.text.trim().toLowerCase(),
                    imageUrl: imageUrlController.text.trim().isEmpty
                        ? null
                        : imageUrlController.text.trim(),
                    localAssetName: localAssetController.text.trim().isEmpty
                        ? null
                        : localAssetController.text.trim(),
                  ));
                }
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(existing == null
                        ? 'Category added successfully.'
                        : 'Category updated.'),
                  ),
                );
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text('Error: $e')));
              }
            },
            child: Text(existing == null ? 'Add' : 'Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleActive(CategoryModel category) async {
    final categoryService = context.read<CategoryService>();
    try {
      if (category.isActive) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Deactivate Category'),
            content: Text('Deactivate "${category.name}"?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Deactivate'),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
        await categoryService.deactivateCategory(category.categoryId);
      } else {
        await categoryService.activateCategory(category.categoryId);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(category.isActive ? 'Category deactivated.' : 'Category activated.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }



  Widget _buildCategoryImage(CategoryModel category) {
    if (category.imageUrl != null && category.imageUrl!.isNotEmpty) {
      return Image.network(
        category.imageUrl!,
        width: 48,
        height: 48,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.category, size: 36, color: AppColors.primary),
      );
    }
    if (category.localAssetName != null && category.localAssetName!.isNotEmpty) {
      return Image.asset(
        'assets/images/${category.localAssetName}',
        width: 48,
        height: 48,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.category, size: 36, color: AppColors.primary),
      );
    }
    return const Icon(Icons.category, size: 36, color: AppColors.primary);
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingAccess) {
      return const Scaffold(body: LoadingWidget(message: 'Verifying access...'));
    }
    if (!_isAdminVerified) {
      return Scaffold(
        appBar: AppBar(title: const Text('Category Management')),
        body: const ErrorStateWidget(errorMessage: 'Access denied.'),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Category Management'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddEditDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Add Category'),
      ),
      body: StreamBuilder<List<CategoryModel>>(
        stream: context.watch<CategoryService>().streamAllCategories(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingWidget(message: 'Loading categories...');
          }
          if (snapshot.hasError) {
            return const ErrorStateWidget(errorMessage: 'Failed to load categories.');
          }

          final categories = snapshot.data ?? [];
          if (categories.isEmpty) {
            return const EmptyStateWidget(
              imageAsset: 'assets/images/placeholder_store.png',
              title: 'No categories yet.',
              subtitle: 'Add your first category.',
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final category = categories[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(width: 48, height: 48, child: _buildCategoryImage(category)),
                  ),
                  title: Text(category.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    category.localAssetName ?? (category.imageUrl ?? 'No image'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Chip(
                        label: Text(
                          category.isActive ? 'Active' : 'Inactive',
                          style: const TextStyle(fontSize: 10, color: Colors.white),
                        ),
                        backgroundColor: category.isActive ? AppColors.success : Colors.grey,
                        padding: EdgeInsets.zero,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _openAddEditDialog(existing: category),
                        tooltip: 'Edit',
                      ),
                      IconButton(
                        icon: Icon(
                          category.isActive ? Icons.toggle_on : Icons.toggle_off,
                          color: category.isActive ? AppColors.success : Colors.grey,
                        ),
                        onPressed: () => _toggleActive(category),
                        tooltip: category.isActive ? 'Deactivate' : 'Activate',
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
