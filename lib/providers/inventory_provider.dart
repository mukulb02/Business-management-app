import 'package:flutter/foundation.dart';
import '../models/inventory_item.dart';
import '../services/firestore_service.dart';

class InventoryProvider extends ChangeNotifier {
  final FirestoreService _firestoreService;

  InventoryProvider(this._firestoreService) {
    _firestoreService.inventoryStream().listen(
      (items) {
        _items = items;
        isLoading = false;
        errorMessage = null;
        notifyListeners();
      },
      onError: (Object e) {
        isLoading = false;
        errorMessage = e.toString();
        notifyListeners();
      },
    );
  }

  List<InventoryItem> _items = [];
  List<InventoryItem> get items => _items;
  List<InventoryItem> get lowStockItems => _items.where((i) => i.isLowStock).toList();
  bool isLoading = true;
  String? errorMessage;

  Future<void> addItem(InventoryItem item) => _firestoreService.addInventoryItem(item);
  Future<void> updateItem(InventoryItem item) => _firestoreService.updateInventoryItem(item);
  Future<void> deleteItem(String id) => _firestoreService.deleteInventoryItem(id);
  Future<void> restock(String id, double addedQuantity) =>
      _firestoreService.adjustInventoryQuantity(id, addedQuantity);
}
