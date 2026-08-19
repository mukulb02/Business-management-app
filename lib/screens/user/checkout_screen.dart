import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/order_provider.dart';
import '../../models/order.dart';
import '../../utils/validators.dart';
import '../../utils/theme.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/app_back_button.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneCtrl = TextEditingController();
  final _line1Ctrl = TextEditingController();
  final _line2Ctrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _pincodeCtrl = TextEditingController();
  String _paymentMethod = 'UPI';
  bool _placing = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().currentUser;
    if (user != null) {
      _phoneCtrl.text = user.phone;
      if (user.addresses.isNotEmpty) {
        final a = user.addresses.first;
        _line1Ctrl.text = a.line1;
        _line2Ctrl.text = a.line2;
        _cityCtrl.text = a.city;
        _stateCtrl.text = a.state;
        _pincodeCtrl.text = a.pincode;
      }
    }
    _phoneCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _line1Ctrl.dispose();
    _line2Ctrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _pincodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    if (!_formKey.currentState!.validate()) return;
    final cart = context.read<CartProvider>();
    final user = context.read<AuthProvider>().currentUser;
    if (user == null || cart.isEmpty) return;

    setState(() => _placing = true);

    final phone = _phoneCtrl.text.trim();
    // Best-effort: save an updated/added phone number back to the profile
    // so it's there next time too. Doesn't block placing the order if it
    // fails for some reason.
    if (phone.isNotEmpty && phone != user.phone) {
      context.read<AuthProvider>().updateProfile(
            name: user.name,
            phone: phone,
            address: user.addresses.isNotEmpty ? user.addresses.first : null,
          );
    }

    final address =
        '${_line1Ctrl.text}${_line2Ctrl.text.isNotEmpty ? ', ${_line2Ctrl.text}' : ''}, ${_cityCtrl.text}, ${_stateCtrl.text} - ${_pincodeCtrl.text}';

    final order = CustomerOrder(
      id: '',
      userId: user.uid,
      userName: user.name,
      userPhone: phone,
      items: cart.lines
          .map((l) => OrderItem(
                productId: l.product.id,
                productName: l.product.name,
                imageUrl: l.product.imageUrls.isNotEmpty ? l.product.imageUrls.first : '',
                price: l.product.effectivePrice,
                quantity: l.quantity,
                customImageUrls: l.customImageUrls,
              ))
          .toList(),
      totalAmount: cart.total,
      shippingAddress: address,
      paymentMethod: _paymentMethod,
      paymentConfirmed: false,
      placedAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    try {
      final orderId = await context.read<OrderProvider>().placeOrder(order);
      cart.clear();
      if (mounted) {
        context.go('/order/$orderId');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Order failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
        leading: const AppBackButton(fallback: '/cart'),
        actions: const [ShopAppBarAction()],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Contact Number', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'WhatsApp / Mobile Number (optional)'),
              ),
              if (_phoneCtrl.text.trim().isEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.amber.shade700, width: 0.5),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, size: 18, color: Colors.amber.shade900),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Add your WhatsApp number so we can send your order status and '
                          'tracking details directly to you.',
                          style: TextStyle(fontSize: 12, color: Colors.amber.shade900),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const Divider(height: 32),
              const Text('Shipping Address', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),
              TextFormField(
                controller: _line1Ctrl,
                decoration: const InputDecoration(labelText: 'Address Line 1'),
                validator: (v) => Validators.required(v, field: 'Address'),
              ),
              const SizedBox(height: 10),
              TextFormField(controller: _line2Ctrl, decoration: const InputDecoration(labelText: 'Address Line 2 (optional)')),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _cityCtrl,
                      decoration: const InputDecoration(labelText: 'City'),
                      validator: (v) => Validators.required(v, field: 'City'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _stateCtrl,
                      decoration: const InputDecoration(labelText: 'State'),
                      validator: (v) => Validators.required(v, field: 'State'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _pincodeCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Pincode'),
                validator: Validators.pincode,
              ),
              const SizedBox(height: 24),
              const Text('Payment Method', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              RadioListTile(
                value: 'UPI',
                groupValue: _paymentMethod,
                title: const Text('UPI (pay & we confirm manually)'),
                onChanged: (v) => setState(() => _paymentMethod = v!),
              ),
              RadioListTile(
                value: 'COD',
                groupValue: _paymentMethod,
                title: const Text('Cash on Delivery'),
                onChanged: (v) => setState(() => _paymentMethod = v!),
              ),
              RadioListTile(
                value: 'Bank Transfer',
                groupValue: _paymentMethod,
                title: const Text('Bank Transfer'),
                onChanged: (v) => setState(() => _paymentMethod = v!),
              ),
              const SizedBox(height: 16),
              Card(
                color: AppColors.primary.withOpacity(0.06),
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Payments are handled manually for now — after placing your order, '
                    'we will share UPI/bank details or confirm COD, and the admin will '
                    'mark your payment as received.',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Order Total', style: TextStyle(fontSize: 16)),
                  Text('₹${cart.total.toStringAsFixed(0)}',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.primary)),
                ],
              ),
              const SizedBox(height: 20),
              PrimaryButton(label: 'Place Order', isLoading: _placing, onPressed: _placeOrder),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
