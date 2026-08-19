import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import '../models/product.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';

class ProductProvider extends ChangeNotifier {
  final FirestoreService _firestoreService;
  final StorageService _storageService;

  ProductProvider(this._firestoreService, this._storageService) {
    _listenActive();
  }

  List<Product> _products = [];
  List<Product> get products => _products;
  bool isLoading = true;
  String? errorMessage;

  String searchQuery = '';
  String? categoryFilter;

  List<Product> get filtered {
    return _products.where((p) {
      final matchesSearch =
          searchQuery.isEmpty || p.name.toLowerCase().contains(searchQuery.toLowerCase());
      final matchesCategory = categoryFilter == null || p.category == categoryFilter;
      return matchesSearch && matchesCategory;
    }).toList();
  }

  List<String> get categories => _products.map((p) => p.category).toSet().toList();

  void _listenActive() {
    _firestoreService.productsStream(activeOnly: true).listen(
      (items) {
        _products = items;
        isLoading = false;
        errorMessage = null;
        notifyListeners();
      },
      onError: (Object e) {
        // Most common cause: a composite Firestore index hasn't been
        // created yet for this query. The error text usually contains a
        // clickable link that creates it automatically — check the debug
        // console/logcat, or open Firestore → Indexes in the console.
        isLoading = false;
        errorMessage = e.toString();
        notifyListeners();
      },
    );
  }

  void setSearchQuery(String query) {
    searchQuery = query;
    notifyListeners();
  }

  void setCategoryFilter(String? category) {
    categoryFilter = category;
    notifyListeners();
  }

  // ---- Admin operations ----

  Future<void> createProduct(Product product, {List<Uint8List> imageBytesList = const []}) async {
    List<String> urls = [];
    for (final bytes in imageBytesList) {
      urls.add(await _storageService.uploadProductImageBytes(bytes));
    }
    final withImages = Product(
      id: '',
      name: product.name,
      description: product.description,
      price: product.price,
      discountPrice: product.discountPrice,
      category: product.category,
      imageUrls: urls,
      isActive: product.isActive,
      stockCount: product.stockCount,
      componentsUsed: product.componentsUsed,
      createdAt: DateTime.now(),
    );
    await _firestoreService.addProduct(withImages);
  }

  Future<void> updateProduct(Product product, {List<Uint8List> newImageBytesList = const []}) async {
    List<String> urls = List.from(product.imageUrls);
    for (final bytes in newImageBytesList) {
      urls.add(await _storageService.uploadProductImageBytes(bytes));
    }
    final updated = Product(
      id: product.id,
      name: product.name,
      description: product.description,
      price: product.price,
      discountPrice: product.discountPrice,
      category: product.category,
      imageUrls: urls,
      isActive: product.isActive,
      stockCount: product.stockCount,
      componentsUsed: product.componentsUsed,
      rating: product.rating,
      ratingCount: product.ratingCount,
      createdAt: product.createdAt,
    );
    await _firestoreService.updateProduct(updated);
  }

  Future<void> deleteProduct(String id) => _firestoreService.deleteProduct(id);

  /// Admin-only stream that includes inactive (hidden) products too.
  Stream<List<Product>> adminProductsStream() => _firestoreService.productsStream(activeOnly: false);
}
