import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/category_model.dart';

class CategoryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const List<Map<String, String>> _defaultCategories = [
    {'name': 'T-Shirts', 'localAssetName': 'cat_tshirts.png'},
    {'name': 'Hoodies', 'localAssetName': 'cat_hoodies.png'},
    {'name': 'Pants', 'localAssetName': 'cat_pants.png'},
    {'name': 'Dresses', 'localAssetName': 'cat_dresses.png'},
    {'name': 'Shoes', 'localAssetName': 'cat_shoes.png'},
    {'name': 'Accessories', 'localAssetName': 'cat_accessories.png'},
    {'name': 'Jackets', 'localAssetName': 'cat_jackets.png'},
  ];

  Future<void> addCategory({
    required String name,
    String? imageUrl,
    String? localAssetName,
  }) async {
    try {
      final ref = _firestore.collection('categories').doc();
      final category = CategoryModel(
        categoryId: ref.id,
        name: name,
        nameLowercase: name.toLowerCase(),
        imageUrl: imageUrl,
        localAssetName: localAssetName,
        isActive: true,
        createdAt: Timestamp.now(),
        updatedAt: Timestamp.now(),
      );
      await ref.set(category.toFirestore());
    } catch (e) {
      print('Error adding category: $e');
      rethrow;
    }
  }

  Future<List<CategoryModel>> getActiveCategories() async {
    try {
      final snapshot = await _firestore
          .collection('categories')
          .where('isActive', isEqualTo: true)
          .get();
      return snapshot.docs.map((d) => CategoryModel.fromFirestore(d)).toList();
    } catch (e) {
      print('Error getting active categories: $e');
      return [];
    }
  }

  Future<List<CategoryModel>> getAllCategories() async {
    try {
      final snapshot = await _firestore.collection('categories').get();
      return snapshot.docs.map((d) => CategoryModel.fromFirestore(d)).toList();
    } catch (e) {
      print('Error getting all categories: $e');
      return [];
    }
  }

  Stream<List<CategoryModel>> streamAllCategories() {
    return _firestore.collection('categories').snapshots().map(
          (snap) => snap.docs.map((d) => CategoryModel.fromFirestore(d)).toList(),
        );
  }

  Future<void> updateCategory(CategoryModel category) async {
    try {
      final updated = category.copyWith(updatedAt: Timestamp.now());
      await _firestore
          .collection('categories')
          .doc(category.categoryId)
          .update(updated.toFirestore());
    } catch (e) {
      print('Error updating category: $e');
      rethrow;
    }
  }

  Future<void> deactivateCategory(String categoryId) async {
    try {
      await _firestore.collection('categories').doc(categoryId).update({
        'isActive': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error deactivating category: $e');
      rethrow;
    }
  }

  Future<void> activateCategory(String categoryId) async {
    try {
      await _firestore.collection('categories').doc(categoryId).update({
        'isActive': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error activating category: $e');
      rethrow;
    }
  }

  /// Seeds default categories into Firestore if they don't already exist.
  Future<int> seedDefaultCategories() async {
    try {
      final existing = await getAllCategories();
      int changes = 0;
      for (final cat in _defaultCategories) {
        final lower = cat['name']!.toLowerCase();
        final existingMatches = existing.where((c) => c.nameLowercase == lower);
        
        if (existingMatches.isEmpty) {
          await addCategory(
            name: cat['name']!,
            localAssetName: cat['localAssetName'],
          );
          changes++;
        } else {
          final existingCategory = existingMatches.first;
          if (!existingCategory.isActive) {
            await activateCategory(existingCategory.categoryId);
            changes++;
          }
        }
      }
      return changes;
    } catch (e) {
      print('Error seeding categories: $e');
      rethrow;
    }
  }
}
