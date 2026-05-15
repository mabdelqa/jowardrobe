import 'package:cloud_firestore/cloud_firestore.dart';

class ProductModel {
  final String productId;
  final String storeId;
  final String ownerId;
  final String name;
  final String nameLowercase;
  final String description;
  final double price;
  final double? discountPrice;
  final String category;
  final List<String> sizes;
  final List<String> colors;
  final int stock;
  final List<String> imageUrls;
  final String audience;
  final String status;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  ProductModel({
    required this.productId,
    required this.storeId,
    required this.ownerId,
    required this.name,
    required this.nameLowercase,
    required this.description,
    required this.price,
    this.discountPrice,
    required this.category,
    required this.sizes,
    required this.colors,
    required this.stock,
    required this.imageUrls,
    this.audience = 'unisex',
    required this.status,
    this.createdAt,
    this.updatedAt,
  });

  factory ProductModel.fromFirestore(DocumentSnapshot doc) {
    final raw = doc.data();
    final data = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
    return ProductModel(
      productId: data['productId'] ?? doc.id,
      storeId: data['storeId'] ?? '',
      ownerId: data['ownerId'] ?? '',
      name: data['name'] ?? '',
      nameLowercase: data['nameLowercase'] ?? '',
      description: data['description'] ?? '',
      price: _readDouble(data['price']),
      discountPrice: data['discountPrice'] is num ? (data['discountPrice'] as num).toDouble() : null,
      category: data['category'] ?? '',
      sizes: _readStringList(data['sizes']),
      colors: _readStringList(data['colors']),
      stock: _readInt(data['stock']),
      imageUrls: _readImageUrls(data['imageUrls']),
      audience: _readAudience(data['audience']),
      status: data['status'] ?? 'active',
      createdAt: _readTimestamp(data['createdAt']),
      updatedAt: _readTimestamp(data['updatedAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'productId': productId,
      'storeId': storeId,
      'ownerId': ownerId,
      'name': name,
      'nameLowercase': nameLowercase,
      'description': description,
      'price': price,
      if (discountPrice != null) 'discountPrice': discountPrice,
      'category': category,
      'sizes': sizes,
      'colors': colors,
      'stock': stock,
      'imageUrls': imageUrls,
      'audience': audience,
      'status': status,
      if (createdAt != null) 'createdAt': createdAt,
      if (updatedAt != null) 'updatedAt': updatedAt,
    };
  }

  ProductModel copyWith({
    String? name,
    String? nameLowercase,
    String? description,
    double? price,
    double? discountPrice,
    String? category,
    List<String>? sizes,
    List<String>? colors,
    int? stock,
    List<String>? imageUrls,
    String? audience,
    String? status,
    Timestamp? updatedAt,
  }) {
    return ProductModel(
      productId: productId,
      storeId: storeId,
      ownerId: ownerId,
      name: name ?? this.name,
      nameLowercase: nameLowercase ?? this.nameLowercase,
      description: description ?? this.description,
      price: price ?? this.price,
      discountPrice: discountPrice ?? this.discountPrice,
      category: category ?? this.category,
      sizes: sizes ?? this.sizes,
      colors: colors ?? this.colors,
      stock: stock ?? this.stock,
      imageUrls: imageUrls ?? this.imageUrls,
      audience: audience ?? this.audience,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static List<String> _readStringList(dynamic value) {
    if (value is! List) return [];
    return value
        .whereType<String>()
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  static List<String> _readImageUrls(dynamic value) {
    return _readStringList(value)
        .where((url) => url.startsWith('https://res.cloudinary.com/'))
        .where((url) => !url.startsWith('data:image'))
        .where((url) => !url.contains('base64'))
        .where((url) => !url.contains('assets/images'))
        .where((url) => !url.contains('placeholder_product'))
        .toList();
  }

  static Timestamp? _readTimestamp(dynamic value) {
    if (value is Timestamp) return value;
    if (value is DateTime) return Timestamp.fromDate(value);
    return null;
  }

  static String _readAudience(dynamic value) {
    const allowed = {'women', 'men', 'kids', 'unisex'};
    if (value is! String) return 'unisex';
    final normalized = value.trim().toLowerCase();
    return allowed.contains(normalized) ? normalized : 'unisex';
  }

  static double _readDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static int _readInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
