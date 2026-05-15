import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/store_service.dart';
import '../../models/store_model.dart';
import '../../core/utils/validators.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/custom_button.dart';

class StoreRegistrationScreen extends StatefulWidget {
  final StoreModel? existingStore;

  const StoreRegistrationScreen({super.key, this.existingStore});

  @override
  State<StoreRegistrationScreen> createState() => _StoreRegistrationScreenState();
}

class _StoreRegistrationScreenState extends State<StoreRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final _phoneController = TextEditingController();
  final _logoUrlController = TextEditingController();
  final _bannerUrlController = TextEditingController();

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.existingStore != null) {
      _nameController.text = widget.existingStore!.storeName;
      _descriptionController.text = widget.existingStore!.description;
      _locationController.text = widget.existingStore!.location;
      _phoneController.text = widget.existingStore!.phone;
      _logoUrlController.text = widget.existingStore!.logoUrl ?? '';
      _bannerUrlController.text = widget.existingStore!.bannerUrl ?? '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _phoneController.dispose();
    _logoUrlController.dispose();
    _bannerUrlController.dispose();
    super.dispose();
  }

  Future<void> _submitStore() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        final storeService = context.read<StoreService>();
        final currentUserUid = FirebaseAuth.instance.currentUser?.uid;

        if (currentUserUid == null) throw Exception('User not logged in');

        if (widget.existingStore != null) {
          // Edit existing store
          final updatedStore = widget.existingStore!.copyWith(
            storeName: _nameController.text.trim(),
            description: _descriptionController.text.trim(),
            location: _locationController.text.trim(),
            phone: _phoneController.text.trim(),
            logoUrl: _logoUrlController.text.trim().isEmpty ? null : _logoUrlController.text.trim(),
            bannerUrl: _bannerUrlController.text.trim().isEmpty ? null : _bannerUrlController.text.trim(),
            status: 'pending',
            isApproved: false,
          );
          await storeService.updateStore(updatedStore);
        } else {
          // Register new store
          await storeService.registerStore(
            ownerId: currentUserUid,
            storeName: _nameController.text.trim(),
            description: _descriptionController.text.trim(),
            location: _locationController.text.trim(),
            phone: _phoneController.text.trim(),
            logoUrl: _logoUrlController.text.trim().isEmpty ? null : _logoUrlController.text.trim(),
            bannerUrl: _bannerUrlController.text.trim().isEmpty ? null : _bannerUrlController.text.trim(),
          );
        }

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.existingStore != null ? 'Store updated and submitted for approval.' : 'Store submitted for admin approval.')),
        );
        Navigator.of(context).pop();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to submit store: ${e.toString()}')),
        );
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingStore != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Store' : 'Register Store')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isEdit ? 'Update Your Store Information' : 'Set up your store',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Please provide accurate details. Admin approval is required before you can list products.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              CustomTextField(
                controller: _nameController,
                label: 'Store Name *',
                validator: (val) => Validators.required(val, message: 'Store Name is required'),
                prefixIcon: const Icon(Icons.store),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _locationController,
                label: 'Location / Address *',
                validator: (val) => Validators.required(val, message: 'Location is required'),
                prefixIcon: const Icon(Icons.location_on),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _phoneController,
                label: 'Business Phone *',
                keyboardType: TextInputType.phone,
                validator: (val) => Validators.required(val, message: 'Phone is required'),
                prefixIcon: const Icon(Icons.phone),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _descriptionController,
                label: 'Description',
                maxLines: 4,
                prefixIcon: const Icon(Icons.description),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _logoUrlController,
                label: 'Logo URL (Optional)',
                keyboardType: TextInputType.url,
                prefixIcon: const Icon(Icons.image),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _bannerUrlController,
                label: 'Banner URL (Optional)',
                keyboardType: TextInputType.url,
                prefixIcon: const Icon(Icons.panorama),
              ),
              const SizedBox(height: 32),
              CustomButton(
                text: isEdit ? 'Update & Resubmit' : 'Register Store',
                onPressed: _submitStore,
                isLoading: _isLoading,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
