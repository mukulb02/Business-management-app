import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/product.dart';

class CartLine {
  final String lineId;
  final Product product;
  int quantity;
  // The customer's own photo(s) to be printed and put in this frame — set
  // for custom/made-to-order frame products, optional (they can send
  // photos via WhatsApp instead). Each cart line keeps its own photos,
  // since re-adding the same frame product with different photos must NOT
  // merge into the earlier line (they're different orders even though
  // it's the same frame style).
  final List<String> customImageUrls;

  CartLine({
    required this.lineId,
    required this.product,
    this.quantity = 1,
    this.customImageUrls = const [],
  });

  double get subtotal => product.effectivePrice * quantity;
}

class CartProvider extends ChangeNotifier {
  final List<CartLine> _lines = [];
  static const _uuid = Uuid();

  List<CartLine> get lines => List.unmodifiable(_lines);
  int get itemCount => _lines.fold(0, (sum, l) => sum + l.quantity);
  double get total => _lines.fold(0.0, (sum, l) => sum + l.subtotal);
  bool get isEmpty => _lines.isEmpty;

  /// Adds a new cart line. Always creates a distinct line rather than
  /// merging into an existing one for the same product — necessary because
  /// each line can carry its own set of custom photos.
  void add(Product product, {int quantity = 1, List<String> customImageUrls = const []}) {
    _lines.add(CartLine(
      lineId: _uuid.v4(),
      product: product,
      quantity: quantity,
      customImageUrls: customImageUrls,
    ));
    notifyListeners();
  }

  void updateQuantity(String lineId, int quantity) {
    if (quantity <= 0) {
      _lines.removeWhere((l) => l.lineId == lineId);
    } else {
      final idx = _lines.indexWhere((l) => l.lineId == lineId);
      if (idx != -1) _lines[idx].quantity = quantity;
    }
    notifyListeners();
  }

  void remove(String lineId) {
    _lines.removeWhere((l) => l.lineId == lineId);
    notifyListeners();
  }

  void clear() {
    _lines.clear();
    notifyListeners();
  }
}
