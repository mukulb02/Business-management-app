import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/order_provider.dart';
import '../../models/order.dart';
import '../../utils/theme.dart';
import '../../utils/constants.dart';
import '../../widgets/order_status_badge.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/stream_error.dart';

class OrderDetailAdminScreen extends StatefulWidget {
  final String orderId;
  const OrderDetailAdminScreen({super.key, required this.orderId});

  @override
  State<OrderDetailAdminScreen> createState() => _OrderDetailAdminScreenState();
}

class _OrderDetailAdminScreenState extends State<OrderDetailAdminScreen> {
  final _trackingCtrl = TextEditingController();
  bool _trackingLoaded = false;
  bool _savingTracking = false;
  DateTime? _pendingDeadline;

  @override
  void dispose() {
    _trackingCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline(CustomerOrder order) async {
    final date = await showDatePicker(
      context: context,
      initialDate: order.dispatchDeadline ?? DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(order.dispatchDeadline ?? DateTime.now()),
    );
    if (time == null) return;
    final deadline = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    await context.read<OrderProvider>().setDispatchDeadline(order.id, deadline);
  }

  @override
  Widget build(BuildContext context) {
    final orderProvider = context.watch<OrderProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Order Detail')),
      body: StreamBuilder<CustomerOrder?>(
        stream: orderProvider.orderDetail(widget.orderId),
        builder: (context, snapshot) {
          if (snapshot.hasError) return StreamError(error: snapshot.error);
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final order = snapshot.data;
          if (order == null) return const Center(child: Text('Order not found'));

          if (!_trackingLoaded) {
            _trackingCtrl.text = order.indiaPostTrackingId ?? '';
            _trackingLoaded = true;
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text('#${order.id.substring(0, 6).toUpperCase()}',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      if (order.isManualOrder) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.blueGrey.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text('Walk-in / Phone Order', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ],
                  ),
                  OrderStatusBadge(status: order.status),
                ],
              ),
              Text(DateFormat('dd MMM yyyy, hh:mm a').format(order.placedAt),
                  style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 16),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Customer: ${order.userName}', style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text('Phone: ${order.userPhone}'),
                      const SizedBox(height: 6),
                      const Text('Shipping Address:', style: TextStyle(fontWeight: FontWeight.w600)),
                      Text(order.shippingAddress),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              const Text('Items', style: TextStyle(fontWeight: FontWeight.bold)),
              ...order.items.map((item) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(item.productName, style: const TextStyle(fontWeight: FontWeight.w600)),
                              ),
                              Text('₹${item.subtotal.toStringAsFixed(0)}'),
                            ],
                          ),
                          Text('Qty: ${item.quantity} × ₹${item.price.toStringAsFixed(0)}'),
                          const SizedBox(height: 8),
                          if (item.customImageUrls.isNotEmpty) ...[
                            Text('${item.customImageUrls.length} photo(s) to print:',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: item.customImageUrls
                                  .map((url) => GestureDetector(
                                        onTap: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(6),
                                          child: Image.network(url, width: 64, height: 64, fit: BoxFit.cover),
                                        ),
                                      ))
                                  .toList(),
                            ),
                            const SizedBox(height: 4),
                            const Text('Tap a photo to open full size →',
                                style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                          ] else
                            const Text(
                              'No photo uploaded — customer may send it via WhatsApp separately.',
                              style: TextStyle(fontSize: 12, color: AppColors.error),
                            ),
                        ],
                      ),
                    ),
                  )),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total', style: TextStyle(fontWeight: FontWeight.bold)),
                  Text('₹${order.totalAmount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 20),

              const Text('Payment', style: TextStyle(fontWeight: FontWeight.bold)),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${order.paymentMethod} payment received'),
                value: order.paymentConfirmed,
                onChanged: (v) => orderProvider.setPaymentConfirmed(order.id, v),
              ),
              const SizedBox(height: 12),

              const Text('Order Status', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              DropdownButtonFormField<OrderStatus>(
                value: order.status,
                items: OrderStatus.values
                    .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                    .toList(),
                onChanged: (s) {
                  if (s == null || s == order.status) return;
                  if (s == OrderStatus.cancelled) {
                    _confirmCancel(context, order.id);
                  } else {
                    orderProvider.updateStatus(order.id, s);
                  }
                },
              ),
              const SizedBox(height: 20),

              const Text('Dispatch Deadline (reminder)', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_outlined),
                title: Text(order.dispatchDeadline != null
                    ? DateFormat('dd MMM yyyy, hh:mm a').format(order.dispatchDeadline!)
                    : 'Not set'),
                trailing: const Icon(Icons.edit_calendar_outlined),
                onTap: () => _pickDeadline(order),
              ),
              const Text(
                "You'll get a reminder notification as this deadline approaches if the order hasn't shipped.",
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 20),

              const Text('India Post Tracking ID', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              TextField(
                controller: _trackingCtrl,
                decoration: const InputDecoration(hintText: 'e.g. EE123456789IN'),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              PrimaryButton(
                label: 'Save Tracking ID & Mark Dispatched',
                isLoading: _savingTracking,
                onPressed: _trackingCtrl.text.trim().isEmpty
                    ? null
                    : () async {
                        setState(() => _savingTracking = true);
                        await orderProvider.setTrackingId(order.id, _trackingCtrl.text.trim());
                        if (mounted) setState(() => _savingTracking = false);
                      },
              ),
              if (order.indiaPostTrackingId != null && order.indiaPostTrackingId!.isNotEmpty) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => launchUrl(
                    Uri.parse(AppConstants.indiaPostTrackingBaseUrl),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(Icons.local_shipping_outlined),
                  label: const Text('Track this Parcel on India Post'),
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => _sendWhatsAppUpdate(order),
                  icon: const Icon(Icons.chat_outlined, color: Color(0xFF25D366)),
                  label: const Text('Send Tracking Update on WhatsApp'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: Color(0xFF25D366)),
                    foregroundColor: const Color(0xFF25D366),
                  ),
                ),
              ],
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }

  /// Opens WhatsApp with a pre-filled tracking-update message to the
  /// customer's phone number — a free, instant stand-in for automatic SMS,
  /// which in India needs a paid SMS gateway plus DLT template registration
  /// before any message would even deliver.
  Future<void> _sendWhatsAppUpdate(CustomerOrder order) async {
    final digits = order.userPhone.replaceAll(RegExp(r'[^0-9]'), '');
    String phone = digits;
    if (phone.length == 11 && phone.startsWith('0')) {
      phone = phone.substring(1);
    }
    if (phone.length == 10) {
      phone = '91$phone';
    }
    if (phone.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No valid phone number on this order')),
      );
      return;
    }

    final name = order.userName.isNotEmpty ? order.userName : 'there';
    final message = 'Hi $name, your order #${order.id.substring(0, 6).toUpperCase()} from '
        '${AppConstants.appName} has been dispatched!\n\n'
        'Tracking ID: ${order.indiaPostTrackingId}\n'
        'Track it here: ${AppConstants.indiaPostTrackingBaseUrl}\n\n'
        'Thank you for shopping with us!';

    final uri = Uri.parse('https://wa.me/$phone?text=${Uri.encodeComponent(message)}');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _confirmCancel(BuildContext context, String orderId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel this order?'),
        content: const Text(
          'This restores the stock and materials this order used back into inventory. This cannot be undone.',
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
          const SnackBar(content: Text('Order cancelled — stock restored')),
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
}
