import 'package:flutter/foundation.dart';
import '../models/order.dart';
import '../services/firestore_service.dart';

class OrderProvider extends ChangeNotifier {
  final FirestoreService _firestoreService;
  OrderProvider(this._firestoreService);

  Future<String> placeOrder(CustomerOrder order) => _firestoreService.placeOrder(order);

  /// Cancels an order and restores the stock/materials it consumed.
  Future<void> cancelOrder(String orderId) => _firestoreService.cancelOrder(orderId);

  Stream<List<CustomerOrder>> userOrders(String userId) => _firestoreService.userOrdersStream(userId);

  Stream<CustomerOrder?> orderDetail(String orderId) => _firestoreService.orderStream(orderId);

  // ---- Admin operations ----

  Stream<List<CustomerOrder>> allOrders({OrderStatus? statusFilter}) =>
      _firestoreService.allOrdersStream(statusFilter: statusFilter);

  /// Real-time stream of newly-placed orders only (for admin in-app alerts).
  Stream<CustomerOrder> newOrderAlerts() => _firestoreService.newOrderStream();

  Stream<List<CustomerOrder>> ordersDueSoon({int withinHours = 24}) =>
      _firestoreService.ordersDueSoonStream(withinHours: withinHours);

  Future<void> updateStatus(String orderId, OrderStatus status) =>
      _firestoreService.updateOrderStatus(orderId, status);

  Future<void> setTrackingId(String orderId, String trackingId) =>
      _firestoreService.setTrackingId(orderId, trackingId);

  Future<void> setDispatchDeadline(String orderId, DateTime deadline) =>
      _firestoreService.setDispatchDeadline(orderId, deadline);

  Future<void> setPaymentConfirmed(String orderId, bool confirmed) =>
      _firestoreService.setPaymentConfirmed(orderId, confirmed);
}
