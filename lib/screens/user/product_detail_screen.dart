import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../providers/product_provider.dart';
import '../../providers/cart_provider.dart';
import '../../models/product.dart';
import '../../services/storage_service.dart';
import '../../utils/theme.dart';
import '../../utils/constants.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/app_back_button.dart';

class ProductDetailScreen extends StatefulWidget {
  final String productId;
  const ProductDetailScreen({super.key, required this.productId});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  // Each entry is one photo: bytes for the local preview, and the
  // Cloudinary URL once the upload finishes (null while still uploading).
  final List<_PickedPhoto> _photos = [];

  Future<void> _pickPhotos() async {
    final picker = ImagePicker();
    final files = await picker.pickMultiImage(imageQuality: 90);
    if (files.isEmpty) return;

    for (final file in files) {
      final bytes = await file.readAsBytes();
      final photo = _PickedPhoto(bytes: bytes);
      setState(() => _photos.add(photo));

      try {
        final url = await context.read<StorageService>().uploadProductImageBytes(bytes);
        if (mounted) setState(() => photo.url = url);
      } catch (e) {
        if (mounted) setState(() => photo.error = e.toString());
      }
    }
  }

  void _removePhoto(_PickedPhoto photo) => setState(() => _photos.remove(photo));

  @override
  Widget build(BuildContext context) {
    final productProvider = context.watch<ProductProvider>();
    Product? product;
    try {
      product = productProvider.products.firstWhere((p) => p.id == widget.productId);
    } catch (_) {
      product = null;
    }

    if (product == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final anyUploading = _photos.any((p) => p.url == null && p.error == null);

    return Scaffold(
      appBar: AppBar(
        title: Text(product.name),
        leading: const AppBackButton(fallback: '/shop'),
        actions: [
          IconButton(
            icon: const Icon(Icons.shopping_cart_outlined),
            tooltip: 'View Cart',
            onPressed: () => context.push('/cart'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: product.imageUrls.isNotEmpty
                  ? PageView(
                      children: product.imageUrls
                          .map((url) => CachedNetworkImage(imageUrl: url, fit: BoxFit.cover))
                          .toList(),
                    )
                  : Container(color: Colors.grey.shade200, child: const Icon(Icons.image_outlined, size: 64)),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(product.category, style: const TextStyle(color: AppColors.textSecondary)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text('₹${product.effectivePrice.toStringAsFixed(0)}',
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.primary)),
                      if (product.discountPrice != null && product.discountPrice! > 0) ...[
                        const SizedBox(width: 8),
                        Text('₹${product.price.toStringAsFixed(0)}',
                            style: const TextStyle(decoration: TextDecoration.lineThrough, color: AppColors.textSecondary)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    product.inStock ? '${product.stockCount} frame(s) available' : 'Out of stock',
                    style: TextStyle(color: product.inStock ? AppColors.success : AppColors.error, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 16),
                  const Text('Description', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(product.description.isNotEmpty ? product.description : 'No description provided.'),

                  if (product.inStock) ...[
                    const Divider(height: 32),
                    const Text('Your Photo(s)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 6),
                    Text(
                      'This frame is made to order. You can upload your photo(s) now, or skip this and send them '
                      'to us on WhatsApp (${AppConstants.supportPhone}) after placing your order — just mention '
                      'your order number.',
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ..._photos.map((photo) => Stack(
                              children: [
                                Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    image: DecorationImage(image: MemoryImage(photo.bytes), fit: BoxFit.cover),
                                  ),
                                  child: photo.url == null && photo.error == null
                                      ? const Center(
                                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                      : (photo.error != null
                                          ? Container(
                                              decoration: BoxDecoration(
                                                color: Colors.black45,
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: const Icon(Icons.error_outline, color: Colors.white),
                                            )
                                          : null),
                                ),
                                Positioned(
                                  right: 0,
                                  top: 0,
                                  child: GestureDetector(
                                    onTap: () => _removePhoto(photo),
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
                          onTap: _pickPhotos,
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
                    if (_photos.any((p) => p.error != null)) ...[
                      const SizedBox(height: 8),
                      const Text('One or more photos failed to upload — remove and try again.',
                          style: TextStyle(color: AppColors.error, fontSize: 12)),
                    ],
                  ],
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: PrimaryButton(
            label: !product.inStock ? 'Out of Stock' : (anyUploading ? 'Uploading photos…' : 'Add to Cart'),
            icon: Icons.shopping_cart_outlined,
            onPressed: product.inStock && !anyUploading
                ? () {
                    final urls = _photos.where((p) => p.url != null).map((p) => p.url!).toList();
                    context.read<CartProvider>().add(product!, customImageUrls: urls);
                    setState(() => _photos.clear());
                    _showAddedToCartDialog(context);
                  }
                : null,
          ),
        ),
      ),
    );
  }
}

class _PickedPhoto {
  final Uint8List bytes;
  String? url;
  String? error;
  _PickedPhoto({required this.bytes});
}

void _showAddedToCartDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Added to cart'),
      content: const Text('What would you like to do next?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Continue Shopping'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.pop(ctx);
            context.push('/cart');
          },
          child: const Text('Go to Cart'),
        ),
      ],
    ),
  );
}
