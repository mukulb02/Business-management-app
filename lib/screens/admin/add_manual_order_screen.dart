import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../providers/product_provider.dart';
import '../../providers/order_provider.dart';
import '../../models/product.dart';
import '../../models/order.dart';
import '../../services/storage_service.dart';
import '../../utils/validators.dart';
import '../../utils/theme.dart';
import '../../widgets/primary_button.dart';

/// Lets the admin record an order that came in outside the app —
/// in-person at the shop, over the phone, on WhatsApp, etc. It goes
/// through the exact same stock-deduction transaction as an app order, so
/// inventory stays accurate either way; it just isn't tied to a customer
/// account (userId is left blank, so it won't show up in anyone's "My
/// Orders" — the admin tracks it entirely from the Orders tab).
class AddManualOrderScreen extends StatefulWidget {
  const AddManualOrderScreen({super.key});

  @override
  State<AddManualOrderScreen> createState() => _AddManualOrderScreenState();
}

class _AddManualOrderScreenState extends State<AddManualOrderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  String _paymentMethod = 'Cash';
  bool _paymentConfirmed = true; // walk-in sales are usually paid on the spot
  bool _saving = false;

  final List<OrderItem> _lines = [];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  double get _total => _lines.fold(0.0, (sum, l) => sum + l.subtotal);

  void _addProductLine() {
    final products = context.read<ProductProvider>().products.where((p) => p.inStock).toList();
    if (products.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No in-stock products available to add')),
      );
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) {
        Product selected = products.first;
        final qtyCtrl = TextEditingController(text: '1');
        final photos = <_DialogPhoto>[];

        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            Future<void> pickPhotos() async {
              final picker = ImagePicker();
              final files = await picker.pickMultiImage(imageQuality: 90);
              if (files.isEmpty) return;
              for (final file in files) {
                final bytes = await file.readAsBytes();
                final photo = _DialogPhoto(bytes: bytes);
                setDialogState(() => photos.add(photo));
                try {
                  final url = await context.read<StorageService>().uploadProductImageBytes(bytes);
                  setDialogState(() => photo.url = url);
                } catch (e) {
                  setDialogState(() => photo.error = e.toString());
                }
              }
            }

            final anyUploading = photos.any((p) => p.url == null && p.error == null);

            return AlertDialog(
              title: const Text('Add Product'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<Product>(
                      value: selected,
                      isExpanded: true,
                      items: products
                          .map((p) => DropdownMenuItem(
                                value: p,
                                child: Text('${p.name} (₹${p.effectivePrice.toStringAsFixed(0)}, ${p.stockCount} left)',
                                    overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (v) => setDialogState(() => selected = v!),
                      decoration: const InputDecoration(labelText: 'Product'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: qtyCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Quantity'),
                    ),
                    const SizedBox(height: 16),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Photo(s) — optional', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ...photos.map((photo) => Stack(
                              children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    image: DecorationImage(image: MemoryImage(photo.bytes), fit: BoxFit.cover),
                                  ),
                                  child: photo.url == null && photo.error == null
                                      ? const Center(
                                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                      : null,
                                ),
                                Positioned(
                                  right: 0,
                                  top: 0,
                                  child: GestureDetector(
                                    onTap: () => setDialogState(() => photos.remove(photo)),
                                    child: const CircleAvatar(
                                      radius: 9,
                                      backgroundColor: Colors.black54,
                                      child: Icon(Icons.close, size: 12, color: Colors.white),
                                    ),
                                  ),
                                ),
                              ],
                            )),
                        InkWell(
                          onTap: pickPhotos,
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade400),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.add_a_photo_outlined, size: 20),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                TextButton(
                  onPressed: anyUploading
                      ? null
                      : () {
                          final qty = int.tryParse(qtyCtrl.text) ?? 1;
                          if (qty < 1 || qty > selected.stockCount) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Only ${selected.stockCount} in stock')),
                            );
                            return;
                          }
                          setState(() {
                            _lines.add(OrderItem(
                              productId: selected.id,
                              productName: selected.name,
                              imageUrl: selected.imageUrls.isNotEmpty ? selected.imageUrls.first : '',
                              price: selected.effectivePrice,
                              quantity: qty,
                              customImageUrls: photos.where((p) => p.url != null).map((p) => p.url!).toList(),
                            ));
                          });
                          Navigator.pop(ctx);
                        },
                  child: const Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_lines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one product')),
      );
      return;
    }
    setState(() => _saving = true);

    final order = CustomerOrder(
      id: '',
      userId: '', // no app account — this is a walk-in/phone sale
      userName: _nameCtrl.text.trim(),
      userPhone: _phoneCtrl.text.trim(),
      items: _lines,
      totalAmount: _total,
      shippingAddress: _addressCtrl.text.trim().isEmpty ? 'Picked up in person' : _addressCtrl.text.trim(),
      paymentMethod: _paymentMethod,
      paymentConfirmed: _paymentConfirmed,
      placedAt: DateTime.now(),
      updatedAt: DateTime.now(),
      isManualOrder: true,
    );

    try {
      await context.read<OrderProvider>().placeOrder(order);
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save order: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Walk-in / Phone Order')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Customer', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: (v) => Validators.required(v, field: 'Name'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone (optional)'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _addressCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Delivery address (leave blank if picked up in person)',
                ),
              ),
              const Divider(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Items', style: TextStyle(fontWeight: FontWeight.bold)),
                  TextButton.icon(onPressed: _addProductLine, icon: const Icon(Icons.add), label: const Text('Add Product')),
                ],
              ),
              if (_lines.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('No items added yet', style: TextStyle(color: AppColors.textSecondary)),
                ),
              ..._lines.map((line) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: line.customImageUrls.isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.network(line.customImageUrls.first, width: 40, height: 40, fit: BoxFit.cover),
                          )
                        : null,
                    title: Text(line.productName),
                    subtitle: Text('Qty: ${line.quantity} × ₹${line.price.toStringAsFixed(0)}'
                        '${line.customImageUrls.length > 1 ? " • ${line.customImageUrls.length} photos" : ""}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('₹${line.subtotal.toStringAsFixed(0)}'),
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline, color: AppColors.error),
                          onPressed: () => setState(() => _lines.remove(line)),
                        ),
                      ],
                    ),
                  )),
              const Divider(height: 32),
              const Text('Payment', style: TextStyle(fontWeight: FontWeight.bold)),
              DropdownButtonFormField<String>(
                value: _paymentMethod,
                items: ['Cash', 'UPI', 'Bank Transfer', 'COD']
                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                    .toList(),
                onChanged: (v) => setState(() => _paymentMethod = v!),
                decoration: const InputDecoration(labelText: 'Payment Method'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Payment received'),
                value: _paymentConfirmed,
                onChanged: (v) => setState(() => _paymentConfirmed = v),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text('₹${_total.toStringAsFixed(0)}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.primary)),
                ],
              ),
              const SizedBox(height: 20),
              PrimaryButton(label: 'Save Order', isLoading: _saving, onPressed: _submit),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogPhoto {
  final Uint8List bytes;
  String? url;
  String? error;
  _DialogPhoto({required this.bytes});
}
