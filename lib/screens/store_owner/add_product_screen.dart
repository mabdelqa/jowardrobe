import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../services/user_service.dart';
import '../../services/store_service.dart';
import '../../services/product_service.dart';
import '../../services/category_service.dart';
import '../../services/cloudinary_service.dart';
import '../../models/category_model.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/loading_widget.dart';

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _priceController = TextEditingController();
  final _discountController = TextEditingController();
  final _stockController = TextEditingController();

  final _sizesController = TextEditingController(); // comma separated
  final _colorsController = TextEditingController(); // comma separated

  final _cloudinaryService = CloudinaryService();
  final List<XFile> _selectedImages = [];

  String? _selectedCategory;
  String _selectedAudience = 'unisex';
  List<CategoryModel> _categories = [];
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final categoryService = context.read<CategoryService>();
    final cats = await categoryService.getActiveCategories();
    if (mounted) {
      setState(() {
        _categories = cats;
        _isLoading = false;
        if (_categories.isNotEmpty) {
          _selectedCategory = _categories.first.name;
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
        _selectedImages.addAll(images);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to pick images: $e')));
      }
    }
  }

  void _removeSelectedImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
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
      final storeService = context.read<StoreService>();
      final productService = context.read<ProductService>();

      final user = await userService.getCurrentUserData();
      if (user == null || user.storeId == null || user.storeId!.isEmpty) {
        throw 'Please register your store first.';
      }

      final store = await storeService.getStoreById(user.storeId!);
      if (store == null || store.status != 'approved' || !store.isApproved) {
        throw 'Your store must be approved before adding products.';
      }

      final price = double.tryParse(_priceController.text.trim()) ?? 0;
      final discountText = _discountController.text.trim();
      final discountPrice = discountText.isNotEmpty ? double.tryParse(discountText) : null;
      final stock = int.tryParse(_stockController.text.trim()) ?? 0;

      final sizes = _sizesController.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
      final colors = _colorsController.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

      if (sizes.isEmpty) throw 'Please enter at least one size.';
      if (colors.isEmpty) throw 'Please enter at least one color.';

      final imageUrls = await _cloudinaryService.uploadImages(_selectedImages);

      await productService.addProduct(
        storeId: store.storeId,
        ownerId: user.uid,
        name: _nameController.text.trim(),
        description: _descController.text.trim(),
        price: price,
        discountPrice: discountPrice,
        category: _selectedCategory!,
        sizes: sizes,
        colors: colors,
        stock: stock,
        imageUrls: imageUrls,
        audience: _selectedAudience,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Product added successfully.')));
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
        title: const Text('Add Product'),
      ),
      body: _categories.isEmpty
          ? const Center(child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Text('No categories available. Please ask admin to add categories.', textAlign: TextAlign.center),
            ))
          : Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                      label: 'Initial Stock',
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
                        text: 'Save Product',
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
        OutlinedButton.icon(
          onPressed: _isSaving ? null : _pickImages,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: const Text('Select Product Images'),
        ),
        if (_selectedImages.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 104,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _selectedImages.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                return _SelectedImagePreview(
                  image: _selectedImages[index],
                  onRemove: () => _removeSelectedImage(index),
                );
              },
            ),
          ),
        ],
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
        Positioned(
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
        ),
      ],
    );
  }
}
