import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/review_model.dart';

class ReviewService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference get _reviewsRef => _firestore.collection('reviews');

  Future<void> createReview({
    required String productId,
    required String orderId,
    required String userId,
    required String userName,
    required double rating,
    required String comment,
  }) async {
    if (rating < 1 || rating > 5) throw 'Please select a rating.';
    if (comment.trim().isNotEmpty && comment.trim().length < 3) {
      throw 'Comment must be at least 3 characters.';
    }

    final alreadyReviewed = await hasUserReviewedProductInOrder(
      userId: userId,
      orderId: orderId,
      productId: productId,
    );
    if (alreadyReviewed) throw 'You already reviewed this product.';

    final ref = _reviewsRef.doc();
    await ref.set({
      'reviewId': ref.id,
      'productId': productId,
      'orderId': orderId,
      'userId': userId,
      'userName': userName,
      'rating': rating,
      'comment': comment.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<ReviewModel>> streamProductReviews(String productId) {
    return _reviewsRef.where('productId', isEqualTo: productId).snapshots().map((
      snapshot,
    ) {
      final reviews =
          snapshot.docs.map((doc) => ReviewModel.fromFirestore(doc)).toList();
      _sortNewestFirst(reviews);
      return reviews;
    });
  }

  Future<List<ReviewModel>> getProductReviews(String productId) async {
    final snapshot =
        await _reviewsRef.where('productId', isEqualTo: productId).get();
    final reviews =
        snapshot.docs.map((doc) => ReviewModel.fromFirestore(doc)).toList();
    _sortNewestFirst(reviews);
    return reviews;
  }

  Future<bool> hasUserReviewedProductInOrder({
    required String userId,
    required String orderId,
    required String productId,
  }) async {
    final snapshot = await _reviewsRef
        .where('userId', isEqualTo: userId)
        .where('orderId', isEqualTo: orderId)
        .where('productId', isEqualTo: productId)
        .limit(1)
        .get();
    return snapshot.docs.isNotEmpty;
  }

  Future<double> getAverageRating(String productId) async {
    final reviews = await getProductReviews(productId);
    if (reviews.isEmpty) return 0;
    final total = reviews.fold<double>(0, (sum, review) => sum + review.rating);
    return total / reviews.length;
  }

  void _sortNewestFirst(List<ReviewModel> reviews) {
    reviews.sort((a, b) => b.createdDate.compareTo(a.createdDate));
  }
}
