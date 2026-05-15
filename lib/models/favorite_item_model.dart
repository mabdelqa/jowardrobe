import 'package:cloud_firestore/cloud_firestore.dart';

class FavoriteItemModel {
  final String productId;
  final String storeId;
  final String ownerId;
  final String name;
  final String imageUrl;
  final double price;
  final Timestamp? createdAt;

  FavoriteItemModel({
    required this.productId,
    required this.storeId,
    required this.ownerId,
    required this.name,
    required this.imageUrl,
    required this.price,
    this.createdAt,
  });

  factory FavoriteItemModel.fromFirestore(DocumentSnapshot doc) {
    final raw = doc.data();
    final data = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
    return FavoriteItemModel(
      productId: data['productId'] ?? doc.id,
      storeId: data['storeId'] ?? '',
      ownerId: data['ownerId'] ?? '',
      name: data['name'] ?? '',
      imageUrl: _readImageUrl(data['imageUrl']),
      price: _readDouble(data['price']),
      createdAt: _readTimestamp(data['createdAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'productId': productId,
      'storeId': storeId,
      'ownerId': ownerId,
      'name': name,
      'imageUrl': imageUrl,
      'price': price,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
    };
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
}
