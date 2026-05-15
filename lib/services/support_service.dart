import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/support_request_model.dart';

class SupportService {
  static const List<String> statuses = [
    'open',
    'inProgress',
    'resolved',
    'closed',
  ];

  static const List<String> categories = [
    'Order Issue',
    'Payment Problem',
    'Delivery Issue',
    'Return Request',
    'Application Issue',
    'Other',
  ];

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference get _requestsRef =>
      _firestore.collection('supportRequests');

  Future<void> createSupportRequest({
    required String userId,
    required String userName,
    required String userEmail,
    String? orderId,
    required String category,
    required String message,
  }) async {
    if (!categories.contains(category)) {
      throw 'Please select a valid support category.';
    }

    final ref = _requestsRef.doc();
    await ref.set({
      'requestId': ref.id,
      'userId': userId,
      'userName': userName,
      'userEmail': userEmail,
      'orderId': orderId?.trim().isEmpty == true ? null : orderId,
      'category': category,
      'message': message.trim(),
      'status': 'open',
      'supportResponse': '',
      'assignedSupportId': null,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<SupportRequestModel>> streamUserSupportRequests(String userId) {
    return _requestsRef.where('userId', isEqualTo: userId).snapshots().map((
      snapshot,
    ) {
      final requests = snapshot.docs
          .map((doc) => SupportRequestModel.fromFirestore(doc))
          .toList();
      _sortNewestFirst(requests);
      return requests;
    });
  }

  Stream<List<SupportRequestModel>> streamAllSupportRequests() {
    return _requestsRef.snapshots().map((snapshot) {
      final requests = snapshot.docs
          .map((doc) => SupportRequestModel.fromFirestore(doc))
          .toList();
      _sortNewestFirst(requests);
      return requests;
    });
  }

  Stream<SupportRequestModel?> streamSupportRequestById(String requestId) {
    return _requestsRef.doc(requestId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return SupportRequestModel.fromFirestore(doc);
    });
  }

  Future<void> updateSupportStatus({
    required String requestId,
    required String status,
  }) async {
    _validateStatus(status);
    await _requestsRef.doc(requestId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> addSupportResponse({
    required String requestId,
    required String response,
    required String supportUserId,
  }) async {
    final ref = _requestsRef.doc(requestId);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) throw 'Support request not found.';

      final data = snapshot.data() as Map<String, dynamic>? ?? {};
      final currentStatus = data['status'] ?? 'open';
      transaction.update(ref, {
        'supportResponse': response.trim(),
        'assignedSupportId': supportUserId,
        if (currentStatus == 'open') 'status': 'inProgress',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> closeSupportRequest(String requestId) async {
    await updateSupportStatus(requestId: requestId, status: 'closed');
  }

  Future<void> updateSupportRequest({
    required String requestId,
    required String status,
    required String response,
    required String supportUserId,
  }) async {
    _validateStatus(status);
    await _requestsRef.doc(requestId).update({
      'status': status,
      'supportResponse': response.trim(),
      'assignedSupportId': supportUserId,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  void _validateStatus(String status) {
    if (!statuses.contains(status)) {
      throw 'Invalid support status.';
    }
  }

  void _sortNewestFirst(List<SupportRequestModel> requests) {
    requests.sort((a, b) => b.createdDate.compareTo(a.createdDate));
  }
}
