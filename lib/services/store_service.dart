import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/store_model.dart';

class StoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> registerStore({
    required String ownerId,
    required String storeName,
    required String description,
    required String location,
    required String phone,
    String? logoUrl,
    String? bannerUrl,
  }) async {
    try {
      final storeRef = _firestore.collection('stores').doc();
      final storeId = storeRef.id;

      final newStore = StoreModel(
        storeId: storeId,
        ownerId: ownerId,
        storeName: storeName,
        description: description,
        location: location,
        phone: phone,
        logoUrl: logoUrl,
        bannerUrl: bannerUrl,
        status: 'pending',
        isApproved: false,
        rating: 0,
        totalProducts: 0,
        createdAt: Timestamp.now(),
        updatedAt: Timestamp.now(),
      );

      await storeRef.set(newStore.toFirestore());

      // Update user's storeId
      await _firestore.collection('users').doc(ownerId).update({
        'storeId': storeId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print("Error registering store: $e");
      rethrow;
    }
  }

  Future<StoreModel?> getStoreByOwnerId(String ownerId) async {
    try {
      final snapshot = await _firestore
          .collection('stores')
          .where('ownerId', isEqualTo: ownerId)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return StoreModel.fromFirestore(snapshot.docs.first);
      }
    } catch (e) {
      print("Error getting store by owner ID: $e");
    }
    return null;
  }

  Future<StoreModel?> getStoreById(String storeId) async {
    try {
      final doc = await _firestore.collection('stores').doc(storeId).get();
      if (doc.exists) {
        return StoreModel.fromFirestore(doc);
      }
    } catch (e) {
      print("Error getting store by ID: $e");
    }
    return null;
  }

  Future<void> updateStore(StoreModel store) async {
    try {
      final updatedStore = store.copyWith(updatedAt: Timestamp.now());
      await _firestore.collection('stores').doc(store.storeId).update(updatedStore.toFirestore());
    } catch (e) {
      print("Error updating store: $e");
      rethrow;
    }
  }

  Stream<StoreModel?> streamStoreByOwnerId(String ownerId) {
    return _firestore
        .collection('stores')
        .where('ownerId', isEqualTo: ownerId)
        .limit(1)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isNotEmpty) {
        return StoreModel.fromFirestore(snapshot.docs.first);
      }
      return null;
    });
  }

  Future<List<StoreModel>> getAllStores() async {
    try {
      final snapshot = await _firestore.collection('stores').get();
      return snapshot.docs.map((d) => StoreModel.fromFirestore(d)).toList();
    } catch (e) {
      print('Error getting all stores: $e');
      return [];
    }
  }

  Future<List<StoreModel>> getPendingStores() async {
    try {
      final snapshot = await _firestore
          .collection('stores')
          .where('status', isEqualTo: 'pending')
          .get();
      return snapshot.docs.map((d) => StoreModel.fromFirestore(d)).toList();
    } catch (e) {
      print('Error getting pending stores: $e');
      return [];
    }
  }

  Future<List<StoreModel>> getApprovedStores() async {
    try {
      final snapshot = await _firestore
          .collection('stores')
          .where('status', isEqualTo: 'approved')
          .where('isApproved', isEqualTo: true)
          .get();
      return snapshot.docs.map((d) => StoreModel.fromFirestore(d)).toList();
    } catch (e) {
      print('Error getting approved stores: $e');
      return [];
    }
  }

  Stream<List<StoreModel>> streamAllStores() {
    return _firestore.collection('stores').snapshots().map(
          (snap) => snap.docs.map((d) => StoreModel.fromFirestore(d)).toList(),
        );
  }

  Stream<List<StoreModel>> streamPendingStores() {
    return _firestore
        .collection('stores')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snap) => snap.docs.map((d) => StoreModel.fromFirestore(d)).toList());
  }

  Future<void> approveStore(String storeId) async {
    try {
      await _firestore.collection('stores').doc(storeId).update({
        'status': 'approved',
        'isApproved': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error approving store: $e');
      rethrow;
    }
  }

  Future<void> rejectStore(String storeId) async {
    try {
      await _firestore.collection('stores').doc(storeId).update({
        'status': 'rejected',
        'isApproved': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error rejecting store: $e');
      rethrow;
    }
  }
}
