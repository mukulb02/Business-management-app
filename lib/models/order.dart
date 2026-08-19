enum OrderStatus {
  placed,
  confirmed,
  processing,
  dispatched,
  outForDelivery,
  delivered,
  cancelled,
}

extension OrderStatusX on OrderStatus {
  String get label {
    switch (this) {
      case OrderStatus.placed:
        return 'Order Placed';
      case OrderStatus.confirmed:
        return 'Confirmed';
      case OrderStatus.processing:
        return 'Processing';
      case OrderStatus.dispatched:
        return 'Dispatched';
      case OrderStatus.outForDelivery:
        return 'Out for Delivery';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  static OrderStatus fromString(String value) {
    return OrderStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => OrderStatus.placed,
    );
  }
}

class OrderItem {
  final String productId;
  final String productName;
  final String imageUrl;
  final double price;
  final int quantity;
  // The customer's own photo(s) to be printed and put in this frame — the
  // actual picture(s) the admin prints, laminates, and mounts, distinct
  // from `imageUrl` (the frame product's own catalog photo). Optional —
  // a customer can skip uploading and send photos via WhatsApp instead.
  final List<String> customImageUrls;

  OrderItem({
    required this.productId,
    required this.productName,
    required this.imageUrl,
    required this.price,
    required this.quantity,
    this.customImageUrls = const [],
  });

  double get subtotal => price * quantity;

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      productId: map['productId'] ?? '',
      productName: map['productName'] ?? '',
      imageUrl: map['imageUrl'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
      quantity: (map['quantity'] ?? 1) is int ? map['quantity'] ?? 1 : (map['quantity'] as num).toInt(),
      customImageUrls: map['customImageUrls'] != null
          ? List<String>.from(map['customImageUrls'])
          : (map['customImageUrl'] != null ? [map['customImageUrl'] as String] : const []),
    );
  }

  Map<String, dynamic> toMap() => {
        'productId': productId,
        'productName': productName,
        'imageUrl': imageUrl,
        'price': price,
        'quantity': quantity,
        'customImageUrls': customImageUrls,
      };
}

class CustomerOrder {
  final String id;
  final String userId;
  final String userName;
  final String userPhone;
  final List<OrderItem> items;
  final double totalAmount;
  final String shippingAddress;
  final OrderStatus status;
  final String paymentMethod; // "UPI", "COD", "Bank Transfer"
  final bool paymentConfirmed;
  final String? indiaPostTrackingId;
  final DateTime? dispatchDeadline; // admin-set target date to ship by
  final DateTime placedAt;
  final DateTime updatedAt;
  final String? adminNotes;
  final bool isManualOrder; // true = admin entered this for an in-person/phone sale, not placed via the app

  CustomerOrder({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userPhone,
    required this.items,
    required this.totalAmount,
    required this.shippingAddress,
    this.status = OrderStatus.placed,
    this.paymentMethod = 'UPI',
    this.paymentConfirmed = false,
    this.indiaPostTrackingId,
    this.dispatchDeadline,
    required this.placedAt,
    required this.updatedAt,
    this.adminNotes,
    this.isManualOrder = false,
  });

  factory CustomerOrder.fromMap(String id, Map<String, dynamic> map) {
    return CustomerOrder(
      id: id,
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? '',
      userPhone: map['userPhone'] ?? '',
      items: (map['items'] as List<dynamic>? ?? [])
          .map((i) => OrderItem.fromMap(Map<String, dynamic>.from(i)))
          .toList(),
      totalAmount: (map['totalAmount'] ?? 0).toDouble(),
      shippingAddress: map['shippingAddress'] ?? '',
      status: OrderStatusX.fromString(map['status'] ?? 'placed'),
      paymentMethod: map['paymentMethod'] ?? 'UPI',
      paymentConfirmed: map['paymentConfirmed'] ?? false,
      indiaPostTrackingId: map['indiaPostTrackingId'],
      dispatchDeadline: map['dispatchDeadline'] != null
          ? DateTime.tryParse(map['dispatchDeadline'].toString())
          : null,
      placedAt: map['placedAt'] != null
          ? DateTime.tryParse(map['placedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null
          ? DateTime.tryParse(map['updatedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      adminNotes: map['adminNotes'],
      isManualOrder: map['isManualOrder'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'userName': userName,
      'userPhone': userPhone,
      'items': items.map((i) => i.toMap()).toList(),
      'totalAmount': totalAmount,
      'shippingAddress': shippingAddress,
      'status': status.name,
      'paymentMethod': paymentMethod,
      'paymentConfirmed': paymentConfirmed,
      'indiaPostTrackingId': indiaPostTrackingId,
      'dispatchDeadline': dispatchDeadline?.toIso8601String(),
      'placedAt': placedAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'adminNotes': adminNotes,
      'isManualOrder': isManualOrder,
    };
  }
}
