import 'package:cloud_firestore/cloud_firestore.dart';

class SupportRequestModel {
  final String requestId;
  final String userId;
  final String userName;
  final String userEmail;
  final String? orderId;
  final String category;
  final String message;
  final String status;
  final String supportResponse;
  final String? assignedSupportId;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  const SupportRequestModel({
    required this.requestId,
    required this.userId,
    required this.userName,
    required this.userEmail,
    this.orderId,
    required this.category,
    required this.message,
    required this.status,
    required this.supportResponse,
    this.assignedSupportId,
    this.createdAt,
    this.updatedAt,
  });

  factory SupportRequestModel.fromFirestore(DocumentSnapshot doc) {
    final raw = doc.data();
    final data = raw is Map<String, dynamic> ? raw : <String, dynamic>{};

    return SupportRequestModel(
      requestId: data['requestId'] ?? doc.id,
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? '',
      userEmail: data['userEmail'] ?? '',
      orderId: _readOptionalString(data['orderId']),
      category: data['category'] ?? 'Other',
      message: data['message'] ?? '',
      status: data['status'] ?? 'open',
      supportResponse: data['supportResponse'] ?? '',
      assignedSupportId: _readOptionalString(data['assignedSupportId']),
      createdAt: _readTimestamp(data['createdAt']),
      updatedAt: _readTimestamp(data['updatedAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'requestId': requestId,
      'userId': userId,
      'userName': userName,
      'userEmail': userEmail,
      'orderId': orderId,
      'category': category,
      'message': message,
      'status': status,
      'supportResponse': supportResponse,
      'assignedSupportId': assignedSupportId,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
      'updatedAt': updatedAt ?? FieldValue.serverTimestamp(),
    };
  }

  SupportRequestModel copyWith({
    String? orderId,
    String? category,
    String? message,
    String? status,
    String? supportResponse,
    String? assignedSupportId,
    Timestamp? updatedAt,
  }) {
    return SupportRequestModel(
      requestId: requestId,
      userId: userId,
      userName: userName,
      userEmail: userEmail,
      orderId: orderId ?? this.orderId,
      category: category ?? this.category,
      message: message ?? this.message,
      status: status ?? this.status,
      supportResponse: supportResponse ?? this.supportResponse,
      assignedSupportId: assignedSupportId ?? this.assignedSupportId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  DateTime get createdDate => (createdAt ?? Timestamp.now()).toDate();
  DateTime get updatedDate => (updatedAt ?? createdAt ?? Timestamp.now()).toDate();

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
