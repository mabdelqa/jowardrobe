import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/cart_item_model.dart';
import '../models/product_model.dart';

class CartService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference _itemsRef(String userId) =>
      _firestore.collection('carts').doc(userId).collection('items');

  /// Adds a product to the cart. If same productId+size+color exists, bumps quantity.
  Future<void> addToCart({
    required String userId,
    required ProductModel product,
    required String selectedSize,
    required String selectedColor,
    required int quantity,
  }) async {
    if (quantity <= 0) throw 'Quantity must be at least 1.';
    if (product.stock <= 0) throw 'This product is out of stock.';
    if (quantity > product.stock) throw 'Quantity exceeds available stock.';

    // Check if an identical item (same product + size + color) already exists
    final existing = await _itemsRef(userId)
        .where('productId', isEqualTo: product.productId)
        .where('selectedSize', isEqualTo: selectedSize)
        .where('selectedColor', isEqualTo: selectedColor)
        .get();

    if (existing.docs.isNotEmpty) {
      final existingDoc = existing.docs.first;
      final currentQty = (existingDoc.data() as Map<String, dynamic>)['quantity'] ?? 0;
      final newQty = currentQty + quantity;
      if (newQty > product.stock) throw 'Quantity exceeds available stock.';
      await existingDoc.reference.update({
        'quantity': newQty,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      final ref = _itemsRef(userId).doc();
      final item = CartItemModel(
        cartItemId: ref.id,
        productId: product.productId,
        storeId: product.storeId,
        ownerId: product.ownerId,
        name: product.name,
        imageUrl: product.imageUrls.isNotEmpty ? product.imageUrls.first : '',
        price: product.discountPrice ?? product.price,
        selectedSize: selectedSize,
        selectedColor: selectedColor,
        quantity: quantity,
        createdAt: Timestamp.now(),
        updatedAt: Timestamp.now(),
      );
      await ref.set(item.toFirestore());
    }
  }

  Future<List<CartItemModel>> getCartItems(String userId) async {
    try {
      final snap = await _itemsRef(userId).get();
      return snap.docs.map((d) => CartItemModel.fromFirestore(d)).toList();
    } catch (e) {
      print('Error getting cart items: $e');
      return [];
    }
  }

  Stream<List<CartItemModel>> streamCartItems(String userId) {
    return _itemsRef(userId).snapshots().map(
        (snap) => snap.docs.map((d) => CartItemModel.fromFirestore(d)).toList());
  }

  Future<void> updateQuantity({
    required String userId,
    required String cartItemId,
    required int quantity,
  }) async {
    if (quantity <= 0) return;
    await _itemsRef(userId).doc(cartItemId).update({
      'quantity': quantity,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> removeFromCart({
    required String userId,
    required String cartItemId,
  }) async {
    await _itemsRef(userId).doc(cartItemId).delete();
  }

  Future<void> clearCart(String userId) async {
    final snap = await _itemsRef(userId).get();
    final batch = _firestore.batch();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}
