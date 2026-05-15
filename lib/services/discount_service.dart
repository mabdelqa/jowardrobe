import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/discount_model.dart';

class DiscountService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference get _discountsRef => _firestore.collection('discounts');

  Future<void> createDiscount({
    required String storeId,
    required String ownerId,
    required String title,
    required double percentage,
    List<String> productIds = const [],
    String? category,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    _validate(
      title: title,
      percentage: percentage,
      productIds: productIds,
      category: category,
      startDate: startDate,
      endDate: endDate,
    );

    final ref = _discountsRef.doc();
    await ref.set({
      'discountId': ref.id,
      'storeId': storeId,
      'ownerId': ownerId,
      'title': title.trim(),
      'percentage': percentage,
      'productIds': productIds,
      'category': category?.trim().isEmpty == true ? null : category?.trim(),
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<DiscountModel>> streamStoreDiscounts(String ownerId) {
    return _discountsRef.where('ownerId', isEqualTo: ownerId).snapshots().map((
      snapshot,
    ) {
      final discounts =
          snapshot.docs.map((doc) => DiscountModel.fromFirestore(doc)).toList();
      discounts.sort((a, b) => b.start.compareTo(a.start));
      return discounts;
    });
  }

  Future<void> updateDiscount(DiscountModel discount) async {
    await _discountsRef.doc(discount.discountId).update({
      ...discount.toFirestore(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deactivateDiscount(String discountId) async {
    await _discountsRef.doc(discountId).update({
      'isActive': false,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> activateDiscount(String discountId) async {
    await _discountsRef.doc(discountId).update({
      'isActive': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<List<DiscountModel>> getActiveDiscountsForStore(String storeId) async {
    final now = Timestamp.now();
    final snapshot = await _discountsRef
        .where('storeId', isEqualTo: storeId)
        .where('isActive', isEqualTo: true)
        .get();
    return snapshot.docs
        .map((doc) => DiscountModel.fromFirestore(doc))
        .where((discount) {
      final startsOk = discount.startDate == null ||
          discount.startDate!.compareTo(now) <= 0;
      final endsOk =
          discount.endDate == null || discount.endDate!.compareTo(now) >= 0;
      return startsOk && endsOk;
    }).toList();
  }

  void _validate({
    required String title,
    required double percentage,
    required List<String> productIds,
    required String? category,
    required DateTime startDate,
    required DateTime endDate,
  }) {
    if (title.trim().isEmpty) throw 'Title is required.';
    if (percentage <= 0 || percentage > 100) {
      throw 'Percentage must be between 1 and 100.';
    }
    if (!endDate.isAfter(startDate)) {
      throw 'End date must be after start date.';
    }
    final hasCategory = category != null && category.trim().isNotEmpty;
    if (productIds.isEmpty && !hasCategory) {
      throw 'Select a category or at least one product.';
    }
  }
}
