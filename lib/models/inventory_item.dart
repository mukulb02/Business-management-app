/// A raw material / component used to assemble products, e.g.
/// "6x8 Wooden Frame Blank", "Glass Sheet A4", "Cardboard Backing", "Hanging Hooks".
class InventoryItem {
  final String id;
  final String name;
  final String unit; // "pcs", "sheets", "meters", "rolls", etc.
  final double quantityAvailable;
  final double lowStockThreshold; // trigger a reminder when quantityAvailable <= this
  final double? costPerUnit;
  final String? supplier;
  final String? notes;
  final DateTime updatedAt;

  InventoryItem({
    required this.id,
    required this.name,
    required this.unit,
    required this.quantityAvailable,
    required this.lowStockThreshold,
    this.costPerUnit,
    this.supplier,
    this.notes,
    required this.updatedAt,
  });

  bool get isLowStock => quantityAvailable <= lowStockThreshold;
  bool get isOutOfStock => quantityAvailable <= 0;

  factory InventoryItem.fromMap(String id, Map<String, dynamic> map) {
    return InventoryItem(
      id: id,
      name: map['name'] ?? '',
      unit: map['unit'] ?? 'pcs',
      quantityAvailable: (map['quantityAvailable'] ?? 0).toDouble(),
      lowStockThreshold: (map['lowStockThreshold'] ?? 0).toDouble(),
      costPerUnit: map['costPerUnit'] != null ? (map['costPerUnit']).toDouble() : null,
      supplier: map['supplier'],
      notes: map['notes'],
      updatedAt: map['updatedAt'] != null
          ? DateTime.tryParse(map['updatedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'unit': unit,
      'quantityAvailable': quantityAvailable,
      'lowStockThreshold': lowStockThreshold,
      'costPerUnit': costPerUnit,
      'supplier': supplier,
      'notes': notes,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  InventoryItem copyWith({
    String? name,
    String? unit,
    double? quantityAvailable,
    double? lowStockThreshold,
    double? costPerUnit,
    String? supplier,
    String? notes,
  }) {
    return InventoryItem(
      id: id,
      name: name ?? this.name,
      unit: unit ?? this.unit,
      quantityAvailable: quantityAvailable ?? this.quantityAvailable,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      costPerUnit: costPerUnit ?? this.costPerUnit,
      supplier: supplier ?? this.supplier,
      notes: notes ?? this.notes,
      updatedAt: DateTime.now(),
    );
  }
}
