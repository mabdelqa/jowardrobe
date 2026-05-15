import 'package:cloud_firestore/cloud_firestore.dart';

class AppUserModel {
  final String uid;
  final String fullName;
  final String email;
  final String phone;
  final String role;
  final String requestedRole;
  final String status;
  final String? storeId;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  AppUserModel({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.role,
    required this.requestedRole,
    required this.status,
    this.storeId,
    this.createdAt,
    this.updatedAt,
  });

  factory AppUserModel.fromFirestore(DocumentSnapshot doc) {
    final raw = doc.data();
    final data = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
    return AppUserModel(
      uid: data['uid'] ?? doc.id,
      fullName: data['fullName'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'] ?? '',
      role: data['role'] ?? 'customer',
      requestedRole: data['requestedRole'] ?? 'customer',
      status: data['status'] ?? 'active',
      storeId: data['storeId'],
      createdAt: _readTimestamp(data['createdAt']),
      updatedAt: _readTimestamp(data['updatedAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'role': role,
      'requestedRole': requestedRole,
      'status': status,
      'storeId': storeId,
      if (createdAt != null) 'createdAt': createdAt,
      if (updatedAt != null) 'updatedAt': updatedAt,
    };
  }

  static Timestamp? _readTimestamp(dynamic value) {
    if (value is Timestamp) return value;
    if (value is DateTime) return Timestamp.fromDate(value);
    return null;
  }
}
