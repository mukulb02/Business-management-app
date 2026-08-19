/// A component/material consumed to make this product (e.g. "6x8 wooden frame",
/// "glass sheet", "backing board"). Maps to an [InventoryItem] by [componentId].
class ProductComponentUsage {
  final String componentId;
  final String componentName;
  final double quantityUsed; // quantity of that component consumed per unit sold

  ProductComponentUsage({
    required this.componentId,
    required this.componentName,
    required this.quantityUsed,
  });

  factory ProductComponentUsage.fromMap(Map<String, dynamic> map) {
    return ProductComponentUsage(
      componentId: map['componentId'] ?? '',
      componentName: map['componentName'] ?? '',
      quantityUsed: (map['quantityUsed'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() => {
        'componentId': componentId,
        'componentName': componentName,
        'quantityUsed': quantityUsed,
      };
}

class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final double? discountPrice;
  final String category; // e.g. "Wooden Frame", "Metal Frame", "Collage"
  final List<String> imageUrls;
  final bool isActive; // show/hide in showcase
  final int stockCount; // finished, ready-to-ship units
  final List<ProductComponentUsage> componentsUsed;
  final double rating;
  final int ratingCount;
  final DateTime createdAt;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    this.discountPrice,
    required this.category,
    this.imageUrls = const [],
    this.isActive = true,
    this.stockCount = 0,
    this.componentsUsed = const [],
    this.rating = 0,
    this.ratingCount = 0,
    required this.createdAt,
  });

  double get effectivePrice => discountPrice != null && discountPrice! > 0 ? discountPrice! : price;
  bool get inStock => stockCount > 0;

  factory Product.fromMap(String id, Map<String, dynamic> map) {
    return Product(
      id: id,
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
      discountPrice: map['discountPrice'] != null ? (map['discountPrice']).toDouble() : null,
      category: map['category'] ?? 'General',
      imageUrls: List<String>.from(map['imageUrls'] ?? []),
      isActive: map['isActive'] ?? true,
      stockCount: (map['stockCount'] ?? 0) is int ? map['stockCount'] ?? 0 : (map['stockCount'] as num).toInt(),
      componentsUsed: (map['componentsUsed'] as List<dynamic>? ?? [])
          .map((c) => ProductComponentUsage.fromMap(Map<String, dynamic>.from(c)))
          .toList(),
      rating: (map['rating'] ?? 0).toDouble(),
      ratingCount: (map['ratingCount'] ?? 0) is int ? map['ratingCount'] ?? 0 : (map['ratingCount'] as num).toInt(),
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'discountPrice': discountPrice,
      'category': category,
      'imageUrls': imageUrls,
      'isActive': isActive,
      'stockCount': stockCount,
      'componentsUsed': componentsUsed.map((c) => c.toMap()).toList(),
      'rating': rating,
      'ratingCount': ratingCount,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
