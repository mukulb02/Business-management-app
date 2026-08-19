import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../providers/order_provider.dart';
import '../../models/order.dart';
import '../../widgets/order_status_badge.dart';
import '../../widgets/stream_error.dart';
import '../../widgets/sign_in_prompt.dart';

class OrderHistoryScreen extends StatelessWidget {
  const OrderHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final orderProvider = context.watch<OrderProvider>();

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Orders')),
        body: const SignInPrompt(message: 'Sign in to view and track your orders'),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('My Orders')),
      body: StreamBuilder<List<CustomerOrder>>(
        stream: orderProvider.userOrders(user.uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) return StreamError(error: snapshot.error);
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final orders = snapshot.data!;
          if (orders.isEmpty) return const Center(child: Text('No orders yet'));
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final order = orders[i];
              return Card(
                child: ListTile(
                  onTap: () => context.push('/order/${order.id}'),
                  title: Text('Order #${order.id.substring(0, 6).toUpperCase()}'),
                  subtitle: Text(
                    '${order.items.length} item(s) • ₹${order.totalAmount.toStringAsFixed(0)}\n'
                    '${DateFormat('dd MMM yyyy, hh:mm a').format(order.placedAt)}',
                  ),
                  isThreeLine: true,
                  trailing: OrderStatusBadge(status: order.status),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
