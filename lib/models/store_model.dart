import 'package:cloud_firestore/cloud_firestore.dart';

class StoreModel {
  final String storeId;
  final String ownerId;
  final String storeName;
  final String description;
  final String location;
  final String phone;
  final String? logoUrl;
  final String? bannerUrl;
  final String status;
  final bool isApproved;
  final double rating;
  final int totalProducts;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  StoreModel({
    required this.storeId,
    required this.ownerId,
    required this.storeName,
    required this.description,
    required this.location,
    required this.phone,
    this.logoUrl,
    this.bannerUrl,
    required this.status,
    required this.isApproved,
    required this.rating,
    required this.totalProducts,
    this.createdAt,
    this.updatedAt,
  });

  factory StoreModel.fromFirestore(DocumentSnapshot doc) {
    final raw = doc.data();
    final data = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
    return StoreModel(
      storeId: data['storeId'] ?? doc.id,
      ownerId: data['ownerId'] ?? '',
      storeName: data['storeName'] ?? '',
      description: data['description'] ?? '',
      location: data['location'] ?? '',
      phone: data['phone'] ?? '',
      logoUrl: _readOptionalString(data['logoUrl']),
      bannerUrl: _readOptionalString(data['bannerUrl']),
      status: data['status'] ?? 'pending',
      isApproved: data['isApproved'] ?? false,
      rating: _readDouble(data['rating']),
      totalProducts: _readInt(data['totalProducts']),
      createdAt: _readTimestamp(data['createdAt']),
      updatedAt: _readTimestamp(data['updatedAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'storeId': storeId,
      'ownerId': ownerId,
      'storeName': storeName,
      'description': description,
      'location': location,
      'phone': phone,
      if (logoUrl != null) 'logoUrl': logoUrl,
      if (bannerUrl != null) 'bannerUrl': bannerUrl,
      'status': status,
      'isApproved': isApproved,
      'rating': rating,
      'totalProducts': totalProducts,
      if (createdAt != null) 'createdAt': createdAt,
      if (updatedAt != null) 'updatedAt': updatedAt,
    };
  }

  StoreModel copyWith({
    String? storeName,
    String? description,
    String? location,
    String? phone,
    String? logoUrl,
    String? bannerUrl,
    String? status,
    bool? isApproved,
    double? rating,
    int? totalProducts,
    Timestamp? updatedAt,
  }) {
    return StoreModel(
      storeId: storeId,
      ownerId: ownerId,
      storeName: storeName ?? this.storeName,
      description: description ?? this.description,
      location: location ?? this.location,
      phone: phone ?? this.phone,
      logoUrl: logoUrl ?? this.logoUrl,
      bannerUrl: bannerUrl ?? this.bannerUrl,
      status: status ?? this.status,
      isApproved: isApproved ?? this.isApproved,
      rating: rating ?? this.rating,
      totalProducts: totalProducts ?? this.totalProducts,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static Timestamp? _readTimestamp(dynamic value) {
    if (value is Timestamp) return value;
    if (value is DateTime) return Timestamp.fromDate(value);
    return null;
  }

  static String? _readOptionalString(dynamic value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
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
