import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product.dart';
import '../models/inventory_item.dart';
import '../models/order.dart';

/// Central data-access layer for Firestore. Collections:
///   users/{uid}
///   products/{productId}
///   inventory/{itemId}
///   orders/{orderId}
///   contactMessages/{messageId}
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ---------------- Products ----------------

  Stream<List<Product>> productsStream({bool activeOnly = true}) {
    Query<Map<String, dynamic>> q = _db.collection('products');
    if (activeOnly) q = q.where('isActive', isEqualTo: true);
    return q.orderBy('createdAt', descending: true).snapshots().map(
          (snap) => snap.docs.map((d) => Product.fromMap(d.id, d.data())).toList(),
        );
  }

  Future<Product?> getProduct(String id) async {
    final doc = await _db.collection('products').doc(id).get();
    if (!doc.exists) return null;
    return Product.fromMap(doc.id, doc.data()!);
  }

  Future<String> addProduct(Product product) async {
    final ref = await _db.collection('products').add(product.toMap());
    return ref.id;
  }

  Future<void> updateProduct(Product product) async {
    await _db.collection('products').doc(product.id).update(product.toMap());
  }

  Future<void> deleteProduct(String id) async {
    await _db.collection('products').doc(id).delete();
  }

  // ---------------- Inventory ----------------

  Stream<List<InventoryItem>> inventoryStream() {
    return _db.collection('inventory').orderBy('name').snapshots().map(
          (snap) => snap.docs.map((d) => InventoryItem.fromMap(d.id, d.data())).toList(),
        );
  }

  Stream<List<InventoryItem>> lowStockStream() {
    return inventoryStream().map(
      (items) => items.where((i) => i.isLowStock).toList(),
    );
  }

  Future<String> addInventoryItem(InventoryItem item) async {
    final ref = await _db.collection('inventory').add(item.toMap());
    return ref.id;
  }

  Future<void> updateInventoryItem(InventoryItem item) async {
    await _db.collection('inventory').doc(item.id).update(item.toMap());
  }

  Future<void> deleteInventoryItem(String id) async {
    await _db.collection('inventory').doc(id).delete();
  }

  /// Directly adjust stock (e.g. restocking, or manual correction).
  Future<void> adjustInventoryQuantity(String id, double delta) async {
    await _db.runTransaction((tx) async {
      final ref = _db.collection('inventory').doc(id);
      final snap = await tx.get(ref);
      final current = (snap.data()?['quantityAvailable'] ?? 0).toDouble();
      tx.update(ref, {
        'quantityAvailable': current + delta,
        'updatedAt': DateTime.now().toIso8601String(),
      });
    });
  }

  // ---------------- Orders ----------------

  /// Places an order and atomically deducts each finished-product's stock
  /// AND every raw component/material consumed by those products, so
  /// inventory always reflects what's actually left after a sale.
  Future<String> placeOrder(CustomerOrder order) async {
    final orderRef = _db.collection('orders').doc();

    await _db.runTransaction((tx) async {
      // --- READ PHASE ---
      // Firestore transactions require every read to happen before any
      // write, so we first read every product involved, then every
      // inventory/material item those products consume, and only after
      // all of that do we start writing.
      final productRefs = <DocumentReference<Map<String, dynamic>>>[];
      final productSnaps = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final item in order.items) {
        final ref = _db.collection('products').doc(item.productId);
        productRefs.add(ref);
        productSnaps.add(await tx.get(ref));
      }

      // Aggregate total component consumption across all order lines
      // (in case the same material is used by more than one product).
      final componentDeltas = <String, double>{};
      for (var i = 0; i < order.items.length; i++) {
        final item = order.items[i];
        final snap = productSnaps[i];
        final currentStock = (snap.data()?['stockCount'] ?? 0) is int
            ? (snap.data()?['stockCount'] ?? 0) as int
            : ((snap.data()?['stockCount'] ?? 0) as num).toInt();
        if (currentStock < item.quantity) {
          throw Exception('${item.productName} is out of stock.');
        }
        final componentsUsed = (snap.data()?['componentsUsed'] as List<dynamic>? ?? []);
        for (final c in componentsUsed) {
          final componentId = c['componentId'] as String;
          final qtyPerUnit = (c['quantityUsed'] as num).toDouble();
          componentDeltas[componentId] =
              (componentDeltas[componentId] ?? 0) + (qtyPerUnit * item.quantity);
        }
      }

      final inventoryRefs = <String, DocumentReference<Map<String, dynamic>>>{};
      final inventorySnaps = <String, DocumentSnapshot<Map<String, dynamic>>>{};
      for (final componentId in componentDeltas.keys) {
        final ref = _db.collection('inventory').doc(componentId);
        inventoryRefs[componentId] = ref;
        inventorySnaps[componentId] = await tx.get(ref);
      }

      // --- WRITE PHASE ---
      for (var i = 0; i < order.items.length; i++) {
        final item = order.items[i];
        final currentStock = (productSnaps[i].data()?['stockCount'] ?? 0) is int
            ? (productSnaps[i].data()?['stockCount'] ?? 0) as int
            : ((productSnaps[i].data()?['stockCount'] ?? 0) as num).toInt();
        tx.update(productRefs[i], {'stockCount': currentStock - item.quantity});
      }

      componentDeltas.forEach((componentId, totalUsed) {
        final invSnap = inventorySnaps[componentId]!;
        if (invSnap.exists) {
          final currentQty = (invSnap.data()?['quantityAvailable'] ?? 0).toDouble();
          tx.update(inventoryRefs[componentId]!, {
            'quantityAvailable': currentQty - totalUsed,
            'updatedAt': DateTime.now().toIso8601String(),
          });
        }
      });

      tx.set(orderRef, order.toMap());
    });

    return orderRef.id;
  }

  Stream<List<CustomerOrder>> userOrdersStream(String userId) {
    return _db
        .collection('orders')
        .where('userId', isEqualTo: userId)
        .orderBy('placedAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => CustomerOrder.fromMap(d.id, d.data())).toList());
  }

  Stream<List<CustomerOrder>> allOrdersStream({OrderStatus? statusFilter}) {
    Query<Map<String, dynamic>> q = _db.collection('orders');
    if (statusFilter != null) {
      q = q.where('status', isEqualTo: statusFilter.name);
    }
    return q.orderBy('placedAt', descending: true).snapshots().map(
          (snap) => snap.docs.map((d) => CustomerOrder.fromMap(d.id, d.data())).toList(),
        );
  }

  /// Emits each newly-created order in real time (the initial batch of
  /// already-existing orders on first snapshot is skipped) — used to alert
  /// the admin the instant someone places an order while the admin app is
  /// open, as a free complement to the server-side push notification.
  Stream<CustomerOrder> newOrderStream() {
    bool isFirst = true;
    return _db
        .collection('orders')
        .orderBy('placedAt', descending: true)
        .snapshots()
        .expand((snap) {
      if (isFirst) {
        isFirst = false;
        return const Iterable<CustomerOrder>.empty();
      }
      return snap.docChanges
          .where((c) => c.type == DocumentChangeType.added)
          .map((c) => CustomerOrder.fromMap(c.doc.id, c.doc.data()!));
    });
  }

  Stream<CustomerOrder?> orderStream(String orderId) {
    return _db.collection('orders').doc(orderId).snapshots().map(
          (doc) => doc.exists ? CustomerOrder.fromMap(doc.id, doc.data()!) : null,
        );
  }

  Future<void> updateOrderStatus(String orderId, OrderStatus status) async {
    await _db.collection('orders').doc(orderId).update({
      'status': status.name,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<void> setTrackingId(String orderId, String trackingId) async {
    await _db.collection('orders').doc(orderId).update({
      'indiaPostTrackingId': trackingId,
      'status': OrderStatus.dispatched.name,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<void> setDispatchDeadline(String orderId, DateTime deadline) async {
    await _db.collection('orders').doc(orderId).update({
      'dispatchDeadline': deadline.toIso8601String(),
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  /// Cancels an order and restores the stock that was deducted when it was
  /// placed — both each product's `stockCount` and the raw-material
  /// `inventory` those products consumed. Callable by the order's own
  /// customer (while it's still `placed`/`confirmed` — enforced by
  /// firestore.rules) or by the admin (any time before delivery).
  Future<void> cancelOrder(String orderId) async {
    final orderRef = _db.collection('orders').doc(orderId);

    await _db.runTransaction((tx) async {
      // --- READ PHASE ---
      final orderSnap = await tx.get(orderRef);
      if (!orderSnap.exists) throw Exception('Order not found.');
      final order = CustomerOrder.fromMap(orderSnap.id, orderSnap.data()!);

      if (order.status == OrderStatus.cancelled) {
        throw Exception('This order is already cancelled.');
      }
      if (order.status == OrderStatus.delivered) {
        throw Exception('A delivered order cannot be cancelled.');
      }

      final productRefs = <DocumentReference<Map<String, dynamic>>>[];
      final productSnaps = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final item in order.items) {
        final ref = _db.collection('products').doc(item.productId);
        productRefs.add(ref);
        productSnaps.add(await tx.get(ref));
      }

      final componentDeltas = <String, double>{};
      for (var i = 0; i < order.items.length; i++) {
        final item = order.items[i];
        final snap = productSnaps[i];
        if (!snap.exists) continue;
        final componentsUsed = (snap.data()?['componentsUsed'] as List<dynamic>? ?? []);
        for (final c in componentsUsed) {
          final componentId = c['componentId'] as String;
          final qtyPerUnit = (c['quantityUsed'] as num).toDouble();
          componentDeltas[componentId] =
              (componentDeltas[componentId] ?? 0) + (qtyPerUnit * item.quantity);
        }
      }

      final inventoryRefs = <String, DocumentReference<Map<String, dynamic>>>{};
      final inventorySnaps = <String, DocumentSnapshot<Map<String, dynamic>>>{};
      for (final componentId in componentDeltas.keys) {
        final ref = _db.collection('inventory').doc(componentId);
        inventoryRefs[componentId] = ref;
        inventorySnaps[componentId] = await tx.get(ref);
      }

      // --- WRITE PHASE ---
      for (var i = 0; i < order.items.length; i++) {
        final item = order.items[i];
        final snap = productSnaps[i];
        if (!snap.exists) continue;
        final currentStock = (snap.data()?['stockCount'] ?? 0) is int
            ? (snap.data()?['stockCount'] ?? 0) as int
            : ((snap.data()?['stockCount'] ?? 0) as num).toInt();
        tx.update(productRefs[i], {'stockCount': currentStock + item.quantity});
      }

      componentDeltas.forEach((componentId, totalUsed) {
        final invSnap = inventorySnaps[componentId]!;
        if (invSnap.exists) {
          final currentQty = (invSnap.data()?['quantityAvailable'] ?? 0).toDouble();
          tx.update(inventoryRefs[componentId]!, {
            'quantityAvailable': currentQty + totalUsed,
            'updatedAt': DateTime.now().toIso8601String(),
          });
        }
      });

      tx.update(orderRef, {
        'status': OrderStatus.cancelled.name,
        'updatedAt': DateTime.now().toIso8601String(),
      });
    });
  }

  Future<void> setPaymentConfirmed(String orderId, bool confirmed) async {
    await _db.collection('orders').doc(orderId).update({
      'paymentConfirmed': confirmed,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  /// Orders whose admin-set dispatch deadline is within [withinHours] and
  /// which have not yet been dispatched — used to power admin reminders.
  Stream<List<CustomerOrder>> ordersDueSoonStream({int withinHours = 24}) {
    final cutoff = DateTime.now().add(Duration(hours: withinHours));
    return allOrdersStream().map((orders) => orders.where((o) {
          if (o.dispatchDeadline == null) return false;
          if (o.status == OrderStatus.dispatched ||
              o.status == OrderStatus.outForDelivery ||
              o.status == OrderStatus.delivered ||
              o.status == OrderStatus.cancelled) {
            return false;
          }
          return o.dispatchDeadline!.isBefore(cutoff);
        }).toList());
  }

  // ---------------- Contact / Support ----------------

  Future<void> sendContactMessage({
    required String userId,
    required String name,
    required String email,
    required String message,
  }) async {
    await _db.collection('contactMessages').add({
      'userId': userId,
      'name': name,
      'email': email,
      'message': message,
      'createdAt': DateTime.now().toIso8601String(),
      'resolved': false,
    });
  }

  Future<void> setContactMessageResolved(String id, bool resolved) async {
    await _db.collection('contactMessages').doc(id).update({'resolved': resolved});
  }

  Stream<List<Map<String, dynamic>>> contactMessagesStream() {
    return _db
        .collection('contactMessages')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => {'id': d.id, ...d.data()}).toList());
  }
}
