import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/order_provider.dart';
import '../../models/order.dart';
import '../../widgets/order_status_badge.dart';
import '../../widgets/stream_error.dart';

class ManageOrdersScreen extends StatefulWidget {
  const ManageOrdersScreen({super.key});

  @override
  State<ManageOrdersScreen> createState() => _ManageOrdersScreenState();
}

class _ManageOrdersScreenState extends State<ManageOrdersScreen> {
  OrderStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final orderProvider = context.watch<OrderProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Manage Orders')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/admin/order/new'),
        icon: const Icon(Icons.add),
        label: const Text('Walk-in Order'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              children: [
                _FilterChip(label: 'All', selected: _filter == null, onTap: () => setState(() => _filter = null)),
                ...OrderStatus.values.map((s) => _FilterChip(
                      label: s.label,
                      selected: _filter == s,
                      onTap: () => setState(() => _filter = s),
                    )),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<CustomerOrder>>(
              stream: orderProvider.allOrders(statusFilter: _filter),
              builder: (context, snapshot) {
                if (snapshot.hasError) return StreamError(error: snapshot.error);
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final orders = snapshot.data!;
                if (orders.isEmpty) return const Center(child: Text('No orders'));
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
                  itemCount: orders.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final order = orders[i];
                    return Card(
                      child: ListTile(
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '#${order.id.substring(0, 6).toUpperCase()} — ${order.userName}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (order.isManualOrder) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.blueGrey.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text('Walk-in', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
                              ),
                            ],
                          ],
                        ),
                        subtitle: Text(
                          '₹${order.totalAmount.toStringAsFixed(0)} • ${order.items.length} item(s)\n'
                          '${DateFormat('dd MMM, hh:mm a').format(order.placedAt)}'
                          '${order.paymentConfirmed ? "" : " • Payment pending"}',
                        ),
                        isThreeLine: true,
                        trailing: OrderStatusBadge(status: order.status),
                        onTap: () => context.push('/admin/order/${order.id}'),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(label: Text(label), selected: selected, onSelected: (_) => onTap()),
    );
  }
}
