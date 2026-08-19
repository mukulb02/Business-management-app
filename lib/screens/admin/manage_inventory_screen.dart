import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/inventory_provider.dart';
import '../../utils/theme.dart';
import '../../widgets/stock_level_badge.dart';

class ManageInventoryScreen extends StatelessWidget {
  const ManageInventoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final inventory = context.watch<InventoryProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Raw Materials Inventory')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/admin/inventory/new'),
        icon: const Icon(Icons.add),
        label: const Text('Add Material'),
      ),
      body: inventory.isLoading
          ? const Center(child: CircularProgressIndicator())
          : inventory.errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Could not load materials:\n${inventory.errorMessage}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                )
              : inventory.items.isEmpty
              ? const Center(child: Text('No materials yet — tap + to add one'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
                  itemCount: inventory.items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final item = inventory.items[i];
                    return Card(
                      child: ListTile(
                        title: Text(item.name),
                        subtitle: Text(
                          '${item.quantityAvailable.toStringAsFixed(1)} ${item.unit} available '
                          '(alert below ${item.lowStockThreshold.toStringAsFixed(1)})',
                        ),
                        trailing: StockLevelBadge(item: item),
                        onTap: () => context.push('/admin/inventory/${item.id}/edit'),
                      ),
                    );
                  },
                ),
    );
  }
}
