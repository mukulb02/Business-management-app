import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/order_provider.dart';
import '../../models/order.dart';
import '../../utils/theme.dart';
import '../../widgets/stock_level_badge.dart';
import '../../widgets/order_status_badge.dart';
import '../../widgets/stream_error.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final inventory = context.watch<InventoryProvider>();
    final orderProvider = context.watch<OrderProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: () => auth.signOut()),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {},
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            StreamBuilder<List<CustomerOrder>>(
              stream: orderProvider.allOrders(),
              builder: (context, snap) {
                if (snap.hasError) return StreamError(error: snap.error);
                final orders = snap.data ?? [];
                final pending = orders
                    .where((o) => o.status != OrderStatus.delivered && o.status != OrderStatus.cancelled)
                    .length;
                final today = orders
                    .where((o) =>
                        o.placedAt.year == DateTime.now().year &&
                        o.placedAt.month == DateTime.now().month &&
                        o.placedAt.day == DateTime.now().day)
                    .length;
                return Row(
                  children: [
                    Expanded(child: _StatCard(label: 'Pending Orders', value: '$pending', color: AppColors.warning)),
                    const SizedBox(width: 12),
                    Expanded(child: _StatCard(label: "Today's Orders", value: '$today', color: AppColors.accent)),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            _StatCard(label: 'Low / Out of Stock Materials', value: '${inventory.lowStockItems.length}', color: AppColors.error),
            const SizedBox(height: 24),

            const Text('⚠️ Low Stock Alerts', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            if (inventory.lowStockItems.isEmpty)
              const Text('All materials are sufficiently stocked.', style: TextStyle(color: AppColors.textSecondary))
            else
              ...inventory.lowStockItems.map((item) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.warning_amber_rounded, color: AppColors.warning),
                      title: Text(item.name),
                      subtitle: Text('${item.quantityAvailable.toStringAsFixed(1)} ${item.unit} left (threshold: ${item.lowStockThreshold.toStringAsFixed(1)})'),
                      trailing: StockLevelBadge(item: item),
                      onTap: () => context.push('/admin/inventory/${item.id}/edit'),
                    ),
                  )),

            const SizedBox(height: 24),
            const Text('📦 Dispatch Deadlines Due Soon', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            StreamBuilder<List<CustomerOrder>>(
              stream: orderProvider.ordersDueSoon(withinHours: 48),
              builder: (context, snap) {
                if (snap.hasError) return StreamError(error: snap.error);
                final orders = snap.data ?? [];
                if (orders.isEmpty) {
                  return const Text('No orders due within 48 hours.', style: TextStyle(color: AppColors.textSecondary));
                }
                return Column(
                  children: orders
                      .map((o) => Card(
                            child: ListTile(
                              leading: const Icon(Icons.timer_outlined, color: AppColors.error),
                              title: Text('Order #${o.id.substring(0, 6).toUpperCase()} — ${o.userName}'),
                              subtitle: Text('Dispatch by: ${DateFormat('dd MMM, hh:mm a').format(o.dispatchDeadline!)}'),
                              trailing: OrderStatusBadge(status: o.status),
                              onTap: () => context.push('/admin/order/${o.id}'),
                            ),
                          ))
                      .toList(),
                );
              },
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatCard({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}
