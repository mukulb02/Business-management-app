import 'package:flutter/material.dart';
import '../models/inventory_item.dart';
import '../utils/theme.dart';

class StockLevelBadge extends StatelessWidget {
  final InventoryItem item;
  const StockLevelBadge({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final Color color;
    final String label;
    if (item.isOutOfStock) {
      color = AppColors.error;
      label = 'Out of stock';
    } else if (item.isLowStock) {
      color = AppColors.warning;
      label = 'Low stock';
    } else {
      color = AppColors.success;
      label = 'In stock';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}
