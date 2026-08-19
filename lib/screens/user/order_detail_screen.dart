import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/order_provider.dart';
import '../../models/order.dart';
import '../../utils/theme.dart';
import '../../utils/constants.dart';
import '../../widgets/order_status_badge.dart';
import '../../widgets/stream_error.dart';
import '../../widgets/app_back_button.dart';

class OrderDetailScreen extends StatelessWidget {
  final String orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  static const _timelineSteps = [
    OrderStatus.placed,
    OrderStatus.confirmed,
    OrderStatus.processing,
    OrderStatus.dispatched,
    OrderStatus.outForDelivery,
    OrderStatus.delivered,
  ];

  @override
  Widget build(BuildContext context) {
    final orderProvider = context.watch<OrderProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Details'),
        leading: const AppBackButton(fallback: '/shop'),
        actions: const [ShopAppBarAction()],
      ),
      body: StreamBuilder<CustomerOrder?>(
        stream: orderProvider.orderDetail(orderId),
        builder: (context, snapshot) {
          if (snapshot.hasError) return StreamError(error: snapshot.error);
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final order = snapshot.data;
          if (order == null) return const Center(child: Text('Order not found'));

          final currentIndex = order.status == OrderStatus.cancelled
              ? -1
              : _timelineSteps.indexOf(order.status);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Order #${order.id.substring(0, 6).toUpperCase()}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  OrderStatusBadge(status: order.status),
                ],
              ),
              const SizedBox(height: 4),
              Text(DateFormat('dd MMM yyyy, hh:mm a').format(order.placedAt),
                  style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 20),

              if (order.status != OrderStatus.cancelled) ...[
                const Text('Tracking', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                ..._timelineSteps.asMap().entries.map((entry) {
                  final i = entry.key;
                  final step = entry.value;
                  final done = currentIndex >= i;
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        children: [
                          Icon(done ? Icons.check_circle : Icons.circle_outlined,
                              color: done ? AppColors.success : Colors.grey, size: 20),
                          if (i != _timelineSteps.length - 1)
                            Container(width: 2, height: 28, color: done ? AppColors.success : Colors.grey.shade300),
                        ],
                      ),
                      const SizedBox(width: 10),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(step.label,
                            style: TextStyle(
                                fontWeight: done ? FontWeight.w600 : FontWeight.normal,
                                color: done ? AppColors.textPrimary : AppColors.textSecondary)),
                      ),
                    ],
                  );
                }),
                const SizedBox(height: 12),
              ],

              if (order.indiaPostTrackingId != null && order.indiaPostTrackingId!.isNotEmpty)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.local_shipping_outlined, color: AppColors.primary),
                    title: const Text('India Post Tracking ID'),
                    subtitle: Text(order.indiaPostTrackingId!),
                    trailing: IconButton(
                      icon: const Icon(Icons.open_in_new),
                      onPressed: () => launchUrl(
                        Uri.parse(AppConstants.indiaPostTrackingBaseUrl),
                        mode: LaunchMode.externalApplication,
                      ),
                    ),
                  ),
                ),

              const SizedBox(height: 16),
              const Text('Items', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ...order.items.map((item) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: item.customImageUrls.isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.network(item.customImageUrls.first, width: 44, height: 44, fit: BoxFit.cover),
                          )
                        : null,
                    title: Text(item.productName),
                    subtitle: Text('Qty: ${item.quantity} × ₹${item.price.toStringAsFixed(0)}\n'
                        '${item.customImageUrls.isNotEmpty ? "${item.customImageUrls.length} photo(s) attached" : "No photo attached — send via WhatsApp if you haven't"}'),
                    isThreeLine: true,
                    trailing: Text('₹${item.subtotal.toStringAsFixed(0)}'),
                  )),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text('₹${order.totalAmount.toStringAsFixed(0)}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primary)),
                ],
              ),
              const SizedBox(height: 16),
              const Text('Shipping Address', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(order.shippingAddress),
              const SizedBox(height: 16),
              const Text('Payment', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text('${order.paymentMethod} • ${order.paymentConfirmed ? "Confirmed" : "Pending confirmation"}'),

              if (order.status == OrderStatus.placed || order.status == OrderStatus.confirmed) ...[
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: () => _confirmCancel(context, order.id),
                  icon: const Icon(Icons.cancel_outlined, color: AppColors.error),
                  label: const Text('Cancel Order', style: TextStyle(color: AppColors.error)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.error),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ],

              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: () => context.go('/shop'),
                icon: const Icon(Icons.storefront_outlined),
                label: const Text('Continue Shopping'),
                style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              ),
            ],
          );
        },
      ),
    );
  }
}

Future<void> _confirmCancel(BuildContext context, String orderId) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Cancel this order?'),
      content: const Text(
        'This cannot be undone — you\'ll need to place a new order if you change your mind.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No, keep it')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Yes, cancel', style: TextStyle(color: AppColors.error)),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;

  try {
    await context.read<OrderProvider>().cancelOrder(orderId);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order cancelled')),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not cancel: $e')),
      );
    }
  }
}
