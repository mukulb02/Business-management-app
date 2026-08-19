import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../providers/product_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../models/product.dart';
import '../../utils/validators.dart';
import '../../utils/constants.dart';
import '../../utils/theme.dart';
import '../../widgets/primary_button.dart';

class AddEditProductScreen extends StatefulWidget {
  final String? productId;
  const AddEditProductScreen({super.key, this.productId});

  @override
  State<AddEditProductScreen> createState() => _AddEditProductScreenState();
}

class _AddEditProductScreenState extends State<AddEditProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _discountCtrl = TextEditingController();
  final _stockCtrl = TextEditingController();
  String _category = AppConstants.defaultProductCategories.first;
  bool _isActive = true;
  bool _saving = false;
  Product? _existing;
  List<String> _existingImageUrls = [];
  final List<Uint8List> _newImages = [];
  final List<ProductComponentUsage> _componentsUsed = [];

  bool get isEditing => widget.productId != null;

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      final provider = context.read<ProductProvider>();
      _existing = provider.products.firstWhere(
        (p) => p.id == widget.productId,
        orElse: () => provider.products.first,
      );
      final p = _existing!;
      _nameCtrl.text = p.name;
      _descCtrl.text = p.description;
      _priceCtrl.text = p.price.toString();
      _discountCtrl.text = p.discountPrice?.toString() ?? '';
      _stockCtrl.text = p.stockCount.toString();
      _category = p.category;
      _isActive = p.isActive;
      _existingImageUrls = List.from(p.imageUrls);
      _componentsUsed.addAll(p.componentsUsed);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _discountCtrl.dispose();
    _stockCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final files = await picker.pickMultiImage(imageQuality: 80);
    // Read as bytes (rather than dart:io File) so this works on web too.
    final byteLists = await Future.wait(files.map((f) => f.readAsBytes()));
    setState(() => _newImages.addAll(byteLists));
  }

  void _addComponentRow() {
    final inventory = context.read<InventoryProvider>().items;
    if (inventory.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add materials in the Materials tab first')),
      );
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) {
        String? selectedId = inventory.first.id;
        final qtyCtrl = TextEditingController(text: '1');
        return StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            title: const Text('Add Material Used'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedId,
                  items: inventory
                      .map((i) => DropdownMenuItem(value: i.id, child: Text('${i.name} (${i.unit})')))
                      .toList(),
                  onChanged: (v) => setDialogState(() => selectedId = v),
                  decoration: const InputDecoration(labelText: 'Material'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Quantity used per unit sold'),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              TextButton(
                onPressed: () {
                  final item = inventory.firstWhere((i) => i.id == selectedId);
                  final qty = double.tryParse(qtyCtrl.text) ?? 1;
                  setState(() {
                    _componentsUsed.removeWhere((c) => c.componentId == item.id);
                    _componentsUsed.add(ProductComponentUsage(
                      componentId: item.id,
                      componentName: item.name,
                      quantityUsed: qty,
                    ));
                  });
                  Navigator.pop(ctx);
                },
                child: const Text('Add'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final provider = context.read<ProductProvider>();
    try {
      final product = Product(
        id: _existing?.id ?? '',
        name: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        price: double.parse(_priceCtrl.text),
        discountPrice: _discountCtrl.text.trim().isEmpty ? null : double.tryParse(_discountCtrl.text),
        category: _category,
        imageUrls: _existingImageUrls,
        isActive: _isActive,
        stockCount: int.parse(_stockCtrl.text),
        componentsUsed: _componentsUsed,
        rating: _existing?.rating ?? 0,
        ratingCount: _existing?.ratingCount ?? 0,
        createdAt: _existing?.createdAt ?? DateTime.now(),
      );

      if (isEditing) {
        await provider.updateProduct(product, newImageBytesList: _newImages);
      } else {
        await provider.createProduct(product, imageBytesList: _newImages);
      }
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Save failed: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    if (_existing == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text('Delete "${_existing!.name}"? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirm == true) {
      await context.read<ProductProvider>().deleteProduct(_existing!.id);
      if (mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Product' : 'Add Product'),
        actions: [
          if (isEditing) IconButton(icon: const Icon(Icons.delete_outline), onPressed: _delete),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Photos', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ..._existingImageUrls.map((url) => Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: SizedBox(
                              width: 80,
                              height: 80,
                              child: CachedNetworkImage(imageUrl: url, fit: BoxFit.cover),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            top: 0,
                            child: GestureDetector(
                              onTap: () => setState(() => _existingImageUrls.remove(url)),
                              child: const CircleAvatar(
                                radius: 10,
                                backgroundColor: Colors.black54,
                                child: Icon(Icons.close, size: 14, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      )),
                  ..._newImages.map((bytes) => Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: SizedBox(width: 80, height: 80, child: Image.memory(bytes, fit: BoxFit.cover)),
                          ),
                          Positioned(
                            right: 0,
                            top: 0,
                            child: GestureDetector(
                              onTap: () => setState(() => _newImages.remove(bytes)),
                              child: const CircleAvatar(
                                radius: 10,
                                backgroundColor: Colors.black54,
                                child: Icon(Icons.close, size: 14, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      )),
                  InkWell(
                    onTap: _pickImages,
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade400),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.add_a_photo_outlined),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Product Name'),
                validator: (v) => Validators.required(v, field: 'Name'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: AppConstants.defaultProductCategories.contains(_category) ? _category : null,
                items: AppConstants.defaultProductCategories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setState(() => _category = v!),
                decoration: const InputDecoration(labelText: 'Category'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Price (₹)'),
                      validator: (v) => Validators.positiveNumber(v, field: 'Price'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _discountCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Discount Price (optional)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _stockCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Stock Count (finished units)'),
                validator: (v) => Validators.positiveNumber(v, field: 'Stock'),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Visible in shop'),
                value: _isActive,
                onChanged: (v) => setState(() => _isActive = v),
              ),
              const Divider(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Materials Used per Unit', style: TextStyle(fontWeight: FontWeight.bold)),
                  TextButton.icon(onPressed: _addComponentRow, icon: const Icon(Icons.add), label: const Text('Add')),
                ],
              ),
              const Text(
                'Selling one unit of this product will deduct these quantities from your material inventory.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              ..._componentsUsed.map((c) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(c.componentName),
                    subtitle: Text('${c.quantityUsed} per unit'),
                    trailing: IconButton(
                      icon: const Icon(Icons.remove_circle_outline, color: AppColors.error),
                      onPressed: () => setState(() => _componentsUsed.remove(c)),
                    ),
                  )),
              const SizedBox(height: 24),
              PrimaryButton(label: isEditing ? 'Save Changes' : 'Add Product', isLoading: _saving, onPressed: _save),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
