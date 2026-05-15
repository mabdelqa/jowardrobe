import 'package:cloud_firestore/cloud_firestore.dart';

class CategoryModel {
  final String categoryId;
  final String name;
  final String nameLowercase;
  final String? imageUrl;
  final String? localAssetName;
  final bool isActive;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  CategoryModel({
    required this.categoryId,
    required this.name,
    required this.nameLowercase,
    this.imageUrl,
    this.localAssetName,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  factory CategoryModel.fromFirestore(DocumentSnapshot doc) {
    final raw = doc.data();
    final data = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
    return CategoryModel(
      categoryId: data['categoryId'] ?? doc.id,
      name: data['name'] ?? '',
      nameLowercase: data['nameLowercase'] ?? '',
      imageUrl: _readOptionalString(data['imageUrl']),
      localAssetName: _readOptionalString(data['localAssetName']),
      isActive: data['isActive'] ?? true,
      createdAt: _readTimestamp(data['createdAt']),
      updatedAt: _readTimestamp(data['updatedAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'categoryId': categoryId,
      'name': name,
      'nameLowercase': nameLowercase,
      if (imageUrl != null) 'imageUrl': imageUrl,
      if (localAssetName != null) 'localAssetName': localAssetName,
      'isActive': isActive,
      if (createdAt != null) 'createdAt': createdAt,
      if (updatedAt != null) 'updatedAt': updatedAt,
    };
  }

  CategoryModel copyWith({
    String? name,
    String? nameLowercase,
    String? imageUrl,
    String? localAssetName,
    bool? isActive,
    Timestamp? updatedAt,
  }) {
    return CategoryModel(
      categoryId: categoryId,
      name: name ?? this.name,
      nameLowercase: nameLowercase ?? this.nameLowercase,
      imageUrl: imageUrl ?? this.imageUrl,
      localAssetName: localAssetName ?? this.localAssetName,
      isActive: isActive ?? this.isActive,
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
}
