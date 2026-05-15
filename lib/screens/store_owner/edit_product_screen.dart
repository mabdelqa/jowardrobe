import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../services/user_service.dart';
import '../../services/product_service.dart';
import '../../services/category_service.dart';
import '../../services/cloudinary_service.dart';
import '../../models/category_model.dart';
import '../../models/product_model.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/loading_widget.dart';

class EditProductScreen extends StatefulWidget {
  final ProductModel product;

  const EditProductScreen({super.key, required this.product});

  @override
  State<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends State<EditProductScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _descController;
  late TextEditingController _priceController;
  late TextEditingController _discountController;
  late TextEditingController _stockController;
  late TextEditingController _sizesController;
  late TextEditingController _colorsController;

  final _cloudinaryService = CloudinaryService();
  final List<XFile> _newSelectedImages = [];
  late List<String> _existingImageUrls;

  String? _selectedCategory;
  late String _selectedAudience;
  List<CategoryModel> _categories = [];
  bool _isLoading = true;
  bool _isSaving = false;

  late bool _isActive;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.product.name);
    _descController = TextEditingController(text: widget.product.description);
    _priceController = TextEditingController(text: widget.product.price.toString());
    _discountController = TextEditingController(text: widget.product.discountPrice?.toString() ?? '');
    _stockController = TextEditingController(text: widget.product.stock.toString());
    _existingImageUrls = widget.product.imageUrls
        .map((url) => url.trim())
        .where((url) => url.startsWith('https://res.cloudinary.com/'))
        .where((url) => !url.contains('placeholder_product'))
        .where((url) => !url.contains('assets/images'))
        .toList();
    _sizesController = TextEditingController(text: widget.product.sizes.join(', '));
    _colorsController = TextEditingController(text: widget.product.colors.join(', '));

    _isActive = widget.product.status == 'active';
    _selectedCategory = widget.product.category;
    _selectedAudience = widget.product.audience;

    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final categoryService = context.read<CategoryService>();
    final cats = await categoryService.getActiveCategories();
    if (mounted) {
      setState(() {
        _categories = cats;
        _isLoading = false;
        // Make sure the selected category still exists in the list
        if (_categories.isNotEmpty && !_categories.any((c) => c.name == _selectedCategory)) {
          // If the product's category is inactive or missing, add a dummy one safely
          _categories.add(CategoryModel(
            categoryId: _selectedCategory!,
            name: '${_selectedCategory!} (Inactive)',
            nameLowercase: _selectedCategory!.toLowerCase(),
            isActive: false,
          ));
        }
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _priceController.dispose();
    _discountController.dispose();
    _stockController.dispose();
    _sizesController.dispose();
    _colorsController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    try {
      final images = await _cloudinaryService.pickMultipleImages();
      if (!mounted || images.isEmpty) return;

      setState(() {
        _newSelectedImages.addAll(images);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to pick images: $e')));
      }
    }
  }

  void _removeExistingImage(int index) {
    setState(() {
      _existingImageUrls.removeAt(index);
    });
  }

  void _removeNewSelectedImage(int index) {
    setState(() {
      _newSelectedImages.removeAt(index);
    });
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a category')));
      return;
    }

    setState(() => _isSaving = true);

    try {
      final userService = context.read<UserService>();
      final productService = context.read<ProductService>();
      final user = await userService.getCurrentUserData();
      if (user == null || widget.product.ownerId != user.uid) {
        throw 'Access denied.';
      }

      final price = double.tryParse(_priceController.text.trim()) ?? 0;
      final discountText = _discountController.text.trim();
      final discountPrice = discountText.isNotEmpty ? double.tryParse(discountText) : null;
      final stock = int.tryParse(_stockController.text.trim()) ?? 0;

      final sizes = _sizesController.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
      final colors = _colorsController.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

      if (sizes.isEmpty) throw 'Please enter at least one size.';
      if (colors.isEmpty) throw 'Please enter at least one color.';

      final uploadedImageUrls = await _cloudinaryService.uploadImages(_newSelectedImages);
      final imageUrls = <String>{
        ..._existingImageUrls,
        ...uploadedImageUrls,
      }.toList();

      String newStatus = _isActive ? 'active' : 'inactive';
      // Do not change from deleted to inactive if we don't want to, but we only edit active/inactive generally.
      if (widget.product.status == 'deleted') newStatus = 'deleted';

      final updatedProduct = widget.product.copyWith(
        name: _nameController.text.trim(),
        nameLowercase: _nameController.text.trim().toLowerCase(),
        description: _descController.text.trim(),
        price: price,
        discountPrice: discountPrice,
        category: _selectedCategory,
        audience: _selectedAudience,
        sizes: sizes,
        colors: colors,
        stock: stock,
        imageUrls: imageUrls,
        status: newStatus,
      );

      await productService.updateProduct(updatedProduct);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Product updated successfully.')));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: LoadingWidget());
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Product'),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                title: const Text('Active Status'),
                subtitle: const Text('Set whether the product is currently active.'),
                value: _isActive,
                onChanged: widget.product.status == 'deleted'
                    ? null
                    : (val) => setState(() => _isActive = val),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _nameController,
                label: 'Product Name',
                validator: (val) => val == null || val.trim().isEmpty ? 'Name is required' : null,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _descController,
                label: 'Description',
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _priceController,
                      label: 'Price',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) return 'Price required';
                        final num = double.tryParse(val.trim());
                        if (num == null || num <= 0) return 'Must be > 0';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: CustomTextField(
                      controller: _discountController,
                      label: 'Discount Price (Opt)',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) return null;
                        final disc = double.tryParse(val.trim());
                        final price = double.tryParse(_priceController.text.trim()) ?? 0;
                        if (disc == null || disc < 0) return 'Must be >= 0';
                        if (disc >= price) return 'Must be < Price';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                initialValue: _selectedCategory,
                items: _categories.map<DropdownMenuItem<String>>((c) => DropdownMenuItem<String>(value: c.name, child: Text(c.name))).toList(),
                onChanged: (val) {
                  setState(() => _selectedCategory = val);
                },
                validator: (val) => val == null ? 'Category required' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Audience / Department',
                  border: OutlineInputBorder(),
                ),
                initialValue: _selectedAudience,
                items: const [
                  DropdownMenuItem(value: 'women', child: Text('Women')),
                  DropdownMenuItem(value: 'men', child: Text('Men')),
                  DropdownMenuItem(value: 'kids', child: Text('Kids')),
                  DropdownMenuItem(value: 'unisex', child: Text('Unisex')),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedAudience = val);
                  }
                },
                validator: (val) => val == null ? 'Audience required' : null,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _stockController,
                label: 'Stock',
                keyboardType: TextInputType.number,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Stock required';
                  final num = int.tryParse(val.trim());
                  if (num == null || num < 0) return 'Must be >= 0';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _sizesController,
                label: 'Sizes (Comma separated)',
                hintText: 'e.g. S, M, L, XL',
                validator: (val) => val == null || val.trim().isEmpty ? 'At least one size required' : null,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _colorsController,
                label: 'Colors (Comma separated)',
                hintText: 'e.g. Red, Blue, Black',
                validator: (val) => val == null || val.trim().isEmpty ? 'At least one color required' : null,
              ),
              const SizedBox(height: 16),
              _buildImagePickerSection(),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: CustomButton(
                  text: 'Update Product',
                  isLoading: _isSaving,
                  onPressed: _saveProduct,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImagePickerSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Product Images', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _isSaving ? null : _pickImages,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: const Text('Add Images'),
        ),
        if (_existingImageUrls.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 104,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _existingImageUrls.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                return _ExistingImagePreview(
                  imageUrl: _existingImageUrls[index],
                  onRemove: () => _removeExistingImage(index),
                );
              },
            ),
          ),
        ],
        if (_newSelectedImages.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 104,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _newSelectedImages.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                return _SelectedImagePreview(
                  image: _newSelectedImages[index],
                  onRemove: () => _removeNewSelectedImage(index),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _ExistingImagePreview extends StatelessWidget {
  final String imageUrl;
  final VoidCallback onRemove;

  const _ExistingImagePreview({
    required this.imageUrl,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: CachedNetworkImage(
            imageUrl: imageUrl,
            width: 96,
            height: 96,
            fit: BoxFit.cover,
            placeholder: (context, url) => const SizedBox(
              width: 96,
              height: 96,
              child: Center(child: CircularProgressIndicator()),
            ),
            errorWidget: (context, url, error) => const SizedBox(
              width: 96,
              height: 96,
              child: Center(child: Icon(Icons.broken_image_outlined)),
            ),
          ),
        ),
        _RemoveImageButton(onRemove: onRemove),
      ],
    );
  }
}

class _SelectedImagePreview extends StatelessWidget {
  final XFile image;
  final VoidCallback onRemove;

  const _SelectedImagePreview({
    required this.image,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: FutureBuilder<Uint8List>(
            future: image.readAsBytes(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const SizedBox(
                  width: 96,
                  height: 96,
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              return Image.memory(
                snapshot.data!,
                width: 96,
                height: 96,
                fit: BoxFit.cover,
              );
            },
          ),
        ),
        _RemoveImageButton(onRemove: onRemove),
      ],
    );
  }
}

class _RemoveImageButton extends StatelessWidget {
  final VoidCallback onRemove;

  const _RemoveImageButton({required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 4,
      right: 4,
      child: InkWell(
        onTap: onRemove,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.black54,
            shape: BoxShape.circle,
          ),
          padding: const EdgeInsets.all(2),
          child: const Icon(Icons.close, color: Colors.white, size: 18),
        ),
      ),
    );
  }
}
