import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product_model.dart';

class ProductService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> addProduct({
    required String storeId,
    required String ownerId,
    required String name,
    required String description,
    required double price,
    double? discountPrice,
    required String category,
    required List<String> sizes,
    required List<String> colors,
    required int stock,
    required List<String> imageUrls,
    String audience = 'unisex',
  }) async {
    try {
      final productRef = _firestore.collection('products').doc();
      final productId = productRef.id;

      final newProduct = ProductModel(
        productId: productId,
        storeId: storeId,
        ownerId: ownerId,
        name: name,
        nameLowercase: name.toLowerCase(),
        description: description,
        price: price,
        discountPrice: discountPrice,
        category: category,
        sizes: sizes,
        colors: colors,
        stock: stock,
        imageUrls: imageUrls,
        audience: audience,
        status: 'active',
        createdAt: Timestamp.now(),
        updatedAt: Timestamp.now(),
      );

      // We use a batch or transaction to update the store's totalProducts and add the product
      final batch = _firestore.batch();

      batch.set(productRef, newProduct.toFirestore());

      final storeRef = _firestore.collection('stores').doc(storeId);
      batch.update(storeRef, {
        'totalProducts': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();
    } catch (e) {
      print("Error adding product: $e");
      rethrow;
    }
  }

  Future<void> updateProduct(ProductModel product) async {
    try {
      final updatedProduct = product.copyWith(updatedAt: Timestamp.now());
      await _firestore.collection('products').doc(product.productId).update(updatedProduct.toFirestore());
    } catch (e) {
      print("Error updating product: $e");
      rethrow;
    }
  }

  Future<void> deleteProduct(String productId) async {
    try {
      await _firestore.collection('products').doc(productId).update({
        'status': 'deleted',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      // Optionally decrement store totalProducts, but soft delete might keep it for historical reasons.
      // We'll decrement it so dashboard metrics are accurate.

      // Get the product to find the storeId
      final doc = await _firestore.collection('products').doc(productId).get();
      if(doc.exists) {
        final storeId = doc.data()?['storeId'];
        if(storeId != null) {
           await _firestore.collection('stores').doc(storeId).update({
             'totalProducts': FieldValue.increment(-1),
           });
        }
      }
    } catch (e) {
      print("Error deleting product: $e");
      rethrow;
    }
  }

  Future<void> deactivateProduct(String productId) async {
    try {
      await _firestore.collection('products').doc(productId).update({
        'status': 'inactive',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print("Error deactivating product: $e");
      rethrow;
    }
  }

  Future<void> activateProduct(String productId) async {
    try {
      await _firestore.collection('products').doc(productId).update({
        'status': 'active',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print("Error activating product: $e");
      rethrow;
    }
  }

  Future<List<ProductModel>> getProductsByOwner(String ownerId) async {
    try {
      final snapshot = await _firestore
          .collection('products')
          .where('ownerId', isEqualTo: ownerId)
          .where('status', isNotEqualTo: 'deleted')
          .get();
      return snapshot.docs.map((doc) => ProductModel.fromFirestore(doc)).toList();
    } catch (e) {
      print("Error fetching products by owner: $e");
      return [];
    }
  }

  Future<List<ProductModel>> getProductsByStore(String storeId) async {
    try {
      final snapshot = await _firestore
          .collection('products')
          .where('storeId', isEqualTo: storeId)
          .where('status', isEqualTo: 'active')
          .get();
      return snapshot.docs.map((doc) => ProductModel.fromFirestore(doc)).toList();
    } catch (e) {
      print("Error fetching products by store: $e");
      return [];
    }
  }

  Future<List<ProductModel>> getActiveProducts() async {
    try {
      final snapshot = await _firestore
          .collection('products')
          .where('status', isEqualTo: 'active')
          .get();
      return snapshot.docs.map((doc) => ProductModel.fromFirestore(doc)).toList();
    } catch (e) {
      print("Error fetching active products: $e");
      return [];
    }
  }

  Future<List<ProductModel>> searchProducts(String query) async {
    try {
      final queryLower = query.toLowerCase();
      // Simple startsWith search
      final snapshot = await _firestore
          .collection('products')
          .where('status', isEqualTo: 'active')
          .where('nameLowercase', isGreaterThanOrEqualTo: queryLower)
          .where('nameLowercase', isLessThan: '${queryLower}z')
          .get();
      return snapshot.docs.map((doc) => ProductModel.fromFirestore(doc)).toList();
    } catch (e) {
      print("Error searching products: $e");
      return [];
    }
  }

  Stream<List<ProductModel>> streamProductsByOwner(String ownerId) {
    return _firestore
        .collection('products')
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => ProductModel.fromFirestore(doc)).toList());
  }
}
