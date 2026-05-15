import 'package:cloud_firestore/cloud_firestore.dart';

class DiscountModel {
  final String discountId;
  final String storeId;
  final String ownerId;
  final String title;
  final double percentage;
  final List<String> productIds;
  final String? category;
  final Timestamp? startDate;
  final Timestamp? endDate;
  final bool isActive;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  const DiscountModel({
    required this.discountId,
    required this.storeId,
    required this.ownerId,
    required this.title,
    required this.percentage,
    required this.productIds,
    this.category,
    this.startDate,
    this.endDate,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  factory DiscountModel.fromFirestore(DocumentSnapshot doc) {
    final raw = doc.data();
    final data = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
    return DiscountModel(
      discountId: data['discountId'] ?? doc.id,
      storeId: data['storeId'] ?? '',
      ownerId: data['ownerId'] ?? '',
      title: data['title'] ?? '',
      percentage: _readDouble(data['percentage']),
      productIds: List<String>.from(data['productIds'] ?? []),
      category: _readOptionalString(data['category']),
      startDate: _readTimestamp(data['startDate']),
      endDate: _readTimestamp(data['endDate']),
      isActive: data['isActive'] ?? true,
      createdAt: _readTimestamp(data['createdAt']),
      updatedAt: _readTimestamp(data['updatedAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'discountId': discountId,
      'storeId': storeId,
      'ownerId': ownerId,
      'title': title,
      'percentage': percentage,
      'productIds': productIds,
      'category': category,
      'startDate': startDate,
      'endDate': endDate,
      'isActive': isActive,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
      'updatedAt': updatedAt ?? FieldValue.serverTimestamp(),
    };
  }

  DiscountModel copyWith({
    String? title,
    double? percentage,
    List<String>? productIds,
    String? category,
    Timestamp? startDate,
    Timestamp? endDate,
    bool? isActive,
    Timestamp? updatedAt,
  }) {
    return DiscountModel(
      discountId: discountId,
      storeId: storeId,
      ownerId: ownerId,
      title: title ?? this.title,
      percentage: percentage ?? this.percentage,
      productIds: productIds ?? this.productIds,
      category: category ?? this.category,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  DateTime get start => (startDate ?? Timestamp.now()).toDate();
  DateTime get end => (endDate ?? Timestamp.now()).toDate();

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
}
