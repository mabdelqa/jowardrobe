import 'package:cloud_firestore/cloud_firestore.dart';

double _readDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

int _readInt(dynamic value, {int fallback = 0}) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

class OrderItemModel {
  final String productId;
  final String name;
  final String imageUrl;
  final double price;
  final String selectedSize;
  final String selectedColor;
  final int quantity;

  const OrderItemModel({
    required this.productId,
    required this.name,
    required this.imageUrl,
    required this.price,
    required this.selectedSize,
    required this.selectedColor,
    required this.quantity,
  });

  factory OrderItemModel.fromMap(Map<String, dynamic> data) {
    return OrderItemModel(
      productId: data['productId'] ?? '',
      name: data['name'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      price: _readDouble(data['price']),
      selectedSize: data['selectedSize'] ?? '',
      selectedColor: data['selectedColor'] ?? '',
      quantity: _readInt(data['quantity'], fallback: 1),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'productId': productId,
      'name': name,
      'imageUrl': imageUrl,
      'price': price,
      'selectedSize': selectedSize,
      'selectedColor': selectedColor,
      'quantity': quantity,
    };
  }
}

class OrderModel {
  final String orderId;
  final String orderNumber;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String storeId;
  final String storeOwnerId;
  final String? driverId;
  final List<OrderItemModel> items;
  final double subtotal;
  final double deliveryFee;
  final double total;
  final String paymentMethod;
  final String paymentStatus;
  final String orderStatus;
  final String deliveryAddress;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  const OrderModel({
    required this.orderId,
    required this.orderNumber,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.storeId,
    required this.storeOwnerId,
    this.driverId,
    required this.items,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.orderStatus,
    required this.deliveryAddress,
    this.createdAt,
    this.updatedAt,
  });

  factory OrderModel.fromFirestore(DocumentSnapshot doc) {
    final raw = doc.data();
    final data = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
    final rawItems = data['items'];

    return OrderModel(
      orderId: data['orderId'] ?? doc.id,
      orderNumber: data['orderNumber'] ?? '',
      customerId: data['customerId'] ?? '',
      customerName: data['customerName'] ?? '',
      customerPhone: data['customerPhone'] ?? '',
      storeId: data['storeId'] ?? '',
      storeOwnerId: data['storeOwnerId'] ?? '',
      driverId: data['driverId'],
      items: rawItems is List
          ? rawItems
                .whereType<Map>()
                .map(
                  (item) =>
                      OrderItemModel.fromMap(Map<String, dynamic>.from(item)),
                )
                .toList()
          : <OrderItemModel>[],
      subtotal: _readDouble(data['subtotal']),
      deliveryFee: _readDouble(data['deliveryFee']),
      total: _readDouble(data['total']),
      paymentMethod: data['paymentMethod'] ?? 'cashOnDelivery',
      paymentStatus: data['paymentStatus'] ?? 'pending',
      orderStatus: data['orderStatus'] ?? 'pending',
      deliveryAddress: data['deliveryAddress'] ?? '',
      createdAt: _readTimestamp(data['createdAt']),
      updatedAt: _readTimestamp(data['updatedAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'orderId': orderId,
      'orderNumber': orderNumber,
      'customerId': customerId,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'storeId': storeId,
      'storeOwnerId': storeOwnerId,
      'driverId': driverId,
      'items': items.map((item) => item.toFirestore()).toList(),
      'subtotal': subtotal,
      'deliveryFee': deliveryFee,
      'total': total,
      'paymentMethod': paymentMethod,
      'paymentStatus': paymentStatus,
      'orderStatus': orderStatus,
      'deliveryAddress': deliveryAddress,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
      'updatedAt': updatedAt ?? FieldValue.serverTimestamp(),
    };
  }

  DateTime get createdDate => (createdAt ?? Timestamp.now()).toDate();

  OrderModel copyWith({
    String? orderStatus,
    String? paymentStatus,
    String? driverId,
    Timestamp? updatedAt,
  }) {
    return OrderModel(
      orderId: orderId,
      orderNumber: orderNumber,
      customerId: customerId,
      customerName: customerName,
      customerPhone: customerPhone,
      storeId: storeId,
      storeOwnerId: storeOwnerId,
      driverId: driverId ?? this.driverId,
      items: items,
      subtotal: subtotal,
      deliveryFee: deliveryFee,
      total: total,
      paymentMethod: paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      orderStatus: orderStatus ?? this.orderStatus,
      deliveryAddress: deliveryAddress,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static Timestamp? _readTimestamp(dynamic value) {
    if (value is Timestamp) return value;
    if (value is DateTime) return Timestamp.fromDate(value);
    return null;
  }

  static double _readDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

}
