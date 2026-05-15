import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../models/cart_item_model.dart';
import '../models/order_model.dart';

class OrderService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Uuid _uuid = const Uuid();

  CollectionReference get _ordersRef => _firestore.collection('orders');

  Future<OrderModel> createOrder({
    required String customerId,
    required String customerName,
    required String customerPhone,
    required List<CartItemModel> cartItems,
    required String deliveryAddress,
    required String paymentMethod,
  }) async {
    if (cartItems.isEmpty) {
      throw 'Your cart is empty.';
    }

    final storeIds = cartItems.map((item) => item.storeId).toSet();
    if (storeIds.length > 1) {
      throw 'Please checkout products from one store at a time.';
    }

    final subtotal = cartItems.fold<double>(
      0,
      (runningTotal, item) => runningTotal + item.price * item.quantity,
    );
    const deliveryFee = 0.0;
    final total = subtotal + deliveryFee;
    final ref = _ordersRef.doc();
    final now = Timestamp.now();
    final shortId = _uuid.v4().split('-').first.toUpperCase();
    final orderNumber = 'JW-${DateTime.now().millisecondsSinceEpoch}-$shortId';

    final order = OrderModel(
      orderId: ref.id,
      orderNumber: orderNumber,
      customerId: customerId,
      customerName: customerName,
      customerPhone: customerPhone,
      storeId: cartItems.first.storeId,
      storeOwnerId: cartItems.first.ownerId,
      driverId: null,
      items: cartItems
          .map(
            (item) => OrderItemModel(
              productId: item.productId,
              name: item.name,
              imageUrl: item.imageUrl,
              price: item.price,
              selectedSize: item.selectedSize,
              selectedColor: item.selectedColor,
              quantity: item.quantity,
            ),
          )
          .toList(),
      subtotal: subtotal,
      deliveryFee: deliveryFee,
      total: total,
      paymentMethod: paymentMethod,
      paymentStatus: 'pending',
      orderStatus: 'pending',
      deliveryAddress: deliveryAddress,
      createdAt: now,
      updatedAt: now,
    );

    await ref.set(order.toFirestore());
    return order;
  }

  Future<List<OrderModel>> getCustomerOrders(String customerId) async {
    final snap = await _ordersRef
        .where('customerId', isEqualTo: customerId)
        .get();
    final orders = snap.docs
        .map((doc) => OrderModel.fromFirestore(doc))
        .toList();
    _sortNewestFirst(orders);
    return orders;
  }

  Stream<List<OrderModel>> streamCustomerOrders(String customerId) {
    return _ordersRef
        .where('customerId', isEqualTo: customerId)
        .snapshots()
        .map((snap) {
          final orders = snap.docs
              .map((doc) => OrderModel.fromFirestore(doc))
              .toList();
          _sortNewestFirst(orders);
          return orders;
        });
  }

  Future<OrderModel?> getOrderById(String orderId) async {
    final doc = await _ordersRef.doc(orderId).get();
    if (!doc.exists) return null;
    return OrderModel.fromFirestore(doc);
  }

  Stream<OrderModel?> streamOrderById(String orderId) {
    return _ordersRef.doc(orderId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return OrderModel.fromFirestore(doc);
    });
  }

  Future<List<OrderModel>> getStoreOrders(String storeOwnerId) async {
    final snap = await _ordersRef
        .where('storeOwnerId', isEqualTo: storeOwnerId)
        .get();
    final orders = snap.docs
        .map((doc) => OrderModel.fromFirestore(doc))
        .toList();
    _sortNewestFirst(orders);
    return orders;
  }

  Stream<List<OrderModel>> streamStoreOrders(String storeOwnerId) {
    return _ordersRef
        .where('storeOwnerId', isEqualTo: storeOwnerId)
        .snapshots()
        .map((snap) {
          final orders = snap.docs
              .map((doc) => OrderModel.fromFirestore(doc))
              .toList();
          _sortNewestFirst(orders);
          return orders;
        });
  }

  Future<List<OrderModel>> getDriverOrders(String driverId) async {
    final snap = await _ordersRef.where('driverId', isEqualTo: driverId).get();
    final orders = snap.docs
        .map((doc) => OrderModel.fromFirestore(doc))
        .toList();
    _sortNewestFirst(orders);
    return orders;
  }

  Stream<List<OrderModel>> streamDriverOrders(String driverId) {
    return _ordersRef.where('driverId', isEqualTo: driverId).snapshots().map((
      snap,
    ) {
      final orders = snap.docs
          .map((doc) => OrderModel.fromFirestore(doc))
          .toList();
      _sortNewestFirst(orders);
      return orders;
    });
  }

  Stream<List<OrderModel>> streamAvailableDeliveries() {
    return _ordersRef
        .where('orderStatus', isEqualTo: 'readyForDelivery')
        .where('driverId', isNull: true)
        .snapshots()
        .map((snap) {
          final orders = snap.docs
              .map((doc) => OrderModel.fromFirestore(doc))
              .toList();
          _sortNewestFirst(orders);
          return orders;
        });
  }

  Future<List<OrderModel>> getAvailableDeliveries() async {
    final snap = await _ordersRef
        .where('orderStatus', isEqualTo: 'readyForDelivery')
        .where('driverId', isNull: true)
        .get();
    final orders = snap.docs
        .map((doc) => OrderModel.fromFirestore(doc))
        .toList();
    _sortNewestFirst(orders);
    return orders;
  }

  Future<void> acceptDelivery({
    required String orderId,
    required String driverId,
  }) async {
    final ref = _ordersRef.doc(orderId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) {
        throw 'This delivery was already accepted by another driver.';
      }

      final data = snapshot.data() as Map<String, dynamic>? ?? {};
      final currentStatus = data['orderStatus'] ?? '';
      final currentDriverId = data['driverId'];
      final isUnassigned =
          currentDriverId == null ||
          (currentDriverId is String && currentDriverId.trim().isEmpty);

      if (currentStatus != 'readyForDelivery' || !isUnassigned) {
        throw 'This delivery was already accepted by another driver.';
      }

      transaction.update(ref, {
        'driverId': driverId,
        'orderStatus': 'assignedToDriver',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> updateOrderStatus({
    required String orderId,
    required String status,
  }) async {
    await _ordersRef.doc(orderId).update({
      'orderStatus': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  void _sortNewestFirst(List<OrderModel> orders) {
    orders.sort((a, b) => b.createdDate.compareTo(a.createdDate));
  }
}
