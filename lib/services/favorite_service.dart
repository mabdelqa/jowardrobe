import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/favorite_item_model.dart';
import '../models/product_model.dart';

class FavoriteService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference _itemsRef(String userId) =>
      _firestore.collection('favorites').doc(userId).collection('items');

  Future<void> addFavorite({
    required String userId,
    required ProductModel product,
  }) async {
    final item = FavoriteItemModel(
      productId: product.productId,
      storeId: product.storeId,
      ownerId: product.ownerId,
      name: product.name,
      imageUrl: product.imageUrls.isNotEmpty ? product.imageUrls.first : '',
      price: product.discountPrice ?? product.price,
      createdAt: Timestamp.now(),
    );
    await _itemsRef(userId).doc(product.productId).set(item.toFirestore());
  }

  Future<void> removeFavorite({
    required String userId,
    required String productId,
  }) async {
    await _itemsRef(userId).doc(productId).delete();
  }

  Future<bool> isFavorite({
    required String userId,
    required String productId,
  }) async {
    final doc = await _itemsRef(userId).doc(productId).get();
    return doc.exists;
  }

  Stream<bool> streamIsFavorite({
    required String userId,
    required String productId,
  }) {
    return _itemsRef(userId).doc(productId).snapshots().map((doc) => doc.exists);
  }

  Stream<List<FavoriteItemModel>> streamFavorites(String userId) {
    return _itemsRef(userId).snapshots().map(
        (snap) => snap.docs.map((d) => FavoriteItemModel.fromFirestore(d)).toList());
  }

  Future<List<FavoriteItemModel>> getFavorites(String userId) async {
    try {
      final snap = await _itemsRef(userId).get();
      return snap.docs.map((d) => FavoriteItemModel.fromFirestore(d)).toList();
    } catch (e) {
      print('Error getting favorites: $e');
      return [];
    }
  }
}
