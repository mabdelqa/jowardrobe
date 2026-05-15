import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../services/product_service.dart';
import '../../services/cart_service.dart';
import '../../services/favorite_service.dart';
import '../../services/review_service.dart';
import '../../models/product_model.dart';
import '../../models/review_model.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/custom_button.dart';
import '../../core/utils/formatters.dart';
import '../../core/constants/app_colors.dart';

class ProductDetailsScreen extends StatefulWidget {
  final String productId;

  const ProductDetailsScreen({super.key, required this.productId});

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  String? _selectedSize;
  String? _selectedColor;
  int _quantity = 1;
  bool _isFavorite = false;
  bool _isAddingToCart = false;
  bool _isTogglingFavorite = false;
  ProductModel? _product;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProduct();
  }

  Future<void> _loadProduct() async {
    final productService = context.read<ProductService>();
    final favoriteService = context.read<FavoriteService>();
    final user = FirebaseAuth.instance.currentUser;

    try {
      final products = await productService.getActiveProducts();
      final product = products.firstWhere(
        (p) => p.productId == widget.productId,
        orElse: () => throw Exception('Product not found'),
      );

      bool isFav = false;
      if (user != null) {
        isFav = await favoriteService.isFavorite(userId: user.uid, productId: product.productId);
      }

      if (mounted) {
        setState(() {
          _product = product;
          _isFavorite = isFav;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleFavorite() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _product == null) return;

    setState(() => _isTogglingFavorite = true);
    try {
      final favoriteService = context.read<FavoriteService>();
      if (_isFavorite) {
        await favoriteService.removeFavorite(userId: user.uid, productId: _product!.productId);
      } else {
        await favoriteService.addFavorite(userId: user.uid, product: _product!);
      }
      if (mounted) setState(() => _isFavorite = !_isFavorite);
    } finally {
      if (mounted) setState(() => _isTogglingFavorite = false);
    }
  }

  Future<void> _addToCart() async {
    if (_product == null) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please log in to add to cart.')));
      return;
    }

    // Validation
    if (_product!.stock <= 0) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('This product is out of stock.')));
      return;
    }
    if (_product!.sizes.isNotEmpty && _selectedSize == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please select a size.')));
      return;
    }
    if (_product!.colors.isNotEmpty && _selectedColor == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please select a color.')));
      return;
    }
    if (_quantity > _product!.stock) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Quantity exceeds available stock.')));
      return;
    }

    setState(() => _isAddingToCart = true);
    try {
      await context.read<CartService>().addToCart(
            userId: user.uid,
            product: _product!,
            selectedSize: _selectedSize ?? '',
            selectedColor: _selectedColor ?? '',
            quantity: _quantity,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Added to cart.'), backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _isAddingToCart = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: LoadingWidget());
    }
    if (_product == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Product Details')),
        body: const ErrorStateWidget(errorMessage: 'Product not found.'),
      );
    }

    final product = _product!;

    return Scaffold(
      appBar: AppBar(
        title: Text(product.name),
        actions: [
          _isTogglingFavorite
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                )
              : IconButton(
                  icon: Icon(_isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: _isFavorite ? Colors.red : null),
                  onPressed: _toggleFavorite,
                  tooltip: _isFavorite ? 'Remove from favorites' : 'Add to favorites',
                ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image Section
            _buildImageSection(product),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          product.name,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            Formatters.currency(product.discountPrice ?? product.price),
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          if (product.discountPrice != null && product.discountPrice! > 0)
                            Text(
                              Formatters.currency(product.price),
                              style: const TextStyle(
                                  decoration: TextDecoration.lineThrough, color: Colors.grey),
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Category: ${product.category}',
                      style: TextStyle(color: Colors.grey[700])),
                  const SizedBox(height: 16),
                  Text('Description',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(product.description),

                  // Sizes
                  if (product.sizes.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text('Size',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: product.sizes
                          .map((s) => ChoiceChip(
                                label: Text(s),
                                selected: _selectedSize == s,
                                onSelected: (sel) {
                                  if (sel) setState(() => _selectedSize = s);
                                },
                              ))
                          .toList(),
                    ),
                  ],

                  // Colors
                  if (product.colors.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text('Color',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: product.colors
                          .map((c) => ChoiceChip(
                                label: Text(c),
                                selected: _selectedColor == c,
                                onSelected: (sel) {
                                  if (sel) setState(() => _selectedColor = c);
                                },
                              ))
                          .toList(),
                    ),
                  ],

                  // Quantity
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Quantity',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold)),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline),
                            onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
                          ),
                          Text('$_quantity',
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold)),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: _quantity < product.stock
                                ? () => setState(() => _quantity++)
                                : null,
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (product.stock == 0)
                    const Text('Out of Stock',
                        style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold))
                  else
                    Text('${product.stock} available',
                        style: const TextStyle(color: Colors.grey)),

                  const SizedBox(height: 32),
                  const Divider(),
                  const SizedBox(height: 16),
                  _ReviewsSection(productId: product.productId),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: CustomButton(
            text: product.stock == 0 ? 'Out of Stock' : 'Add to Cart',
            isLoading: _isAddingToCart,
            onPressed: product.stock == 0 ? null : _addToCart,
          ),
        ),
      ),
    );
  }
  final PageController _pageController = PageController();
  int _currentImagePage = 0;

  Widget _buildImageSection(ProductModel product) {
    final validImages = product.imageUrls
        .map((url) => url.trim())
        .where((url) => url.isNotEmpty)
        .where((url) => url.startsWith('http://') || url.startsWith('https://'))
        .where((url) => !url.contains('placeholder_product'))
        .where((url) => !url.contains('assets/images'))
        .toList();

    // Case 1: No valid images — show one placeholder, no scrolling
    if (validImages.isEmpty) {
      return SizedBox(
        height: 300,
        width: double.infinity,
        child: _buildPlaceholder(),
      );
    }

    // Case 2: Exactly one image — show it directly, no PageView
    if (validImages.length == 1) {
      return SizedBox(
        height: 300,
        width: double.infinity,
        child: CachedNetworkImage(
          imageUrl: validImages[0],
          fit: BoxFit.cover,
          width: double.infinity,
          placeholder: (context, url) => const Center(child: CircularProgressIndicator()),
          errorWidget: (context, url, error) => _buildPlaceholder(),
        ),
      );
    }

    // Case 3: Multiple images — PageView with dot indicators
    return Column(
      children: [
        SizedBox(
          height: 300,
          child: PageView.builder(
            controller: _pageController,
            itemCount: validImages.length,
            onPageChanged: (index) {
              setState(() => _currentImagePage = index);
            },
            itemBuilder: (context, index) {
              return CachedNetworkImage(
                imageUrl: validImages[index],
                fit: BoxFit.cover,
                width: double.infinity,
                placeholder: (context, url) => const Center(child: CircularProgressIndicator()),
                errorWidget: (context, url, error) => _buildPlaceholder(),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(validImages.length, (index) {
            return Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _currentImagePage == index
                    ? AppColors.primary
                    : Colors.grey.shade300,
              ),
            );
          }),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildPlaceholder() {
    return Image.asset(
      'assets/images/placeholder_product.png',
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => const ColoredBox(
        color: Color(0xFFF0F0F0),
        child: Center(child: Icon(Icons.inventory_2_outlined, size: 80, color: Colors.grey)),
      ),
    );
  }
}

class _ReviewsSection extends StatelessWidget {
  final String productId;

  const _ReviewsSection({required this.productId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ReviewModel>>(
      stream: context.read<ReviewService>().streamProductReviews(productId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Text('Failed to load reviews.');
        }

        final reviews = snapshot.data ?? [];
        final average = reviews.isEmpty
            ? 0.0
            : reviews.fold<double>(0, (sum, review) => sum + review.rating) /
                reviews.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Reviews',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                if (reviews.isNotEmpty)
                  Text('${average.toStringAsFixed(1)} (${reviews.length})'),
              ],
            ),
            const SizedBox(height: 8),
            if (reviews.isEmpty)
              const Text(
                'No reviews yet.',
                style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
              )
            else
              ...reviews.map((review) => _ReviewCard(review: review)),
          ],
        );
      },
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final ReviewModel review;

  const _ReviewCard({required this.review});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    review.userName.isEmpty ? 'Customer' : review.userName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(5, (index) {
                    return Icon(
                      index < review.rating.round()
                          ? Icons.star
                          : Icons.star_border,
                      color: Colors.amber,
                      size: 16,
                    );
                  }),
                ),
              ],
            ),
            if (review.comment.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(review.comment),
            ],
            const SizedBox(height: 6),
            Text(
              Formatters.date(review.createdDate),
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
