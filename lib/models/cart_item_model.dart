import 'package:cloud_firestore/cloud_firestore.dart';

class CartItemModel {
  final String cartItemId;
  final String productId;
  final String storeId;
  final String ownerId;
  final String name;
  final String imageUrl;
  final double price;
  final String selectedSize;
  final String selectedColor;
  final int quantity;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  CartItemModel({
    required this.cartItemId,
    required this.productId,
    required this.storeId,
    required this.ownerId,
    required this.name,
    required this.imageUrl,
    required this.price,
    required this.selectedSize,
    required this.selectedColor,
    required this.quantity,
    this.createdAt,
    this.updatedAt,
  });

  factory CartItemModel.fromFirestore(DocumentSnapshot doc) {
    final raw = doc.data();
    final data = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
    return CartItemModel(
      cartItemId: data['cartItemId'] ?? doc.id,
      productId: data['productId'] ?? '',
      storeId: data['storeId'] ?? '',
      ownerId: data['ownerId'] ?? '',
      name: data['name'] ?? '',
      imageUrl: _readImageUrl(data['imageUrl']),
      price: _readDouble(data['price']),
      selectedSize: data['selectedSize'] ?? '',
      selectedColor: data['selectedColor'] ?? '',
      quantity: _readInt(data['quantity'], fallback: 1),
      createdAt: _readTimestamp(data['createdAt']),
      updatedAt: _readTimestamp(data['updatedAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'cartItemId': cartItemId,
      'productId': productId,
      'storeId': storeId,
      'ownerId': ownerId,
      'name': name,
      'imageUrl': imageUrl,
      'price': price,
      'selectedSize': selectedSize,
      'selectedColor': selectedColor,
      'quantity': quantity,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
      'updatedAt': updatedAt ?? FieldValue.serverTimestamp(),
    };
  }

  CartItemModel copyWith({int? quantity, Timestamp? updatedAt}) {
    return CartItemModel(
      cartItemId: cartItemId,
      productId: productId,
      storeId: storeId,
      ownerId: ownerId,
      name: name,
      imageUrl: imageUrl,
      price: price,
      selectedSize: selectedSize,
      selectedColor: selectedColor,
      quantity: quantity ?? this.quantity,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static Timestamp? _readTimestamp(dynamic value) {
    if (value is Timestamp) return value;
    if (value is DateTime) return Timestamp.fromDate(value);
    return null;
  }

  static String _readImageUrl(dynamic value) {
    if (value is! String) return '';
    final url = value.trim();
    if (!url.startsWith('https://res.cloudinary.com/')) return '';
    if (url.startsWith('data:image') ||
        url.contains('base64') ||
        url.contains('assets/images') ||
        url.contains('placeholder_product')) {
      return '';
    }
    return url;
  }

  static double _readDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static int _readInt(dynamic value, {int fallback = 0}) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}
