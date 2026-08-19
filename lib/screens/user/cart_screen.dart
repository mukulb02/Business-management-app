import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../providers/cart_provider.dart';
import '../../utils/theme.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/app_back_button.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Cart'),
        leading: const AppBackButton(fallback: '/shop'),
        actions: const [ShopAppBarAction()],
      ),
      body: cart.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Your cart is empty'),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => context.go('/shop'),
                    icon: const Icon(Icons.storefront_outlined),
                    label: const Text('Browse Shop'),
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: cart.lines.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (context, i) {
                final line = cart.lines[i];
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Show the customer's own uploaded photo when present
                    // (what will actually be printed) rather than the
                    // frame's generic catalog photo, so it's obvious which
                    // line is which.
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        width: 64,
                        height: 64,
                        child: line.customImageUrls.isNotEmpty
                            ? CachedNetworkImage(imageUrl: line.customImageUrls.first, fit: BoxFit.cover)
                            : (line.product.imageUrls.isNotEmpty
                                ? CachedNetworkImage(imageUrl: line.product.imageUrls.first, fit: BoxFit.cover)
                                : Container(color: Colors.grey.shade200, child: const Icon(Icons.image_outlined))),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(line.product.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text('₹${line.product.effectivePrice.toStringAsFixed(0)}',
                              style: const TextStyle(color: AppColors.primary)),
                          const SizedBox(height: 4),
                          Text(
                            line.customImageUrls.isNotEmpty
                                ? '${line.customImageUrls.length} photo(s) attached ✓'
                                : 'No photo — send via WhatsApp later',
                            style: TextStyle(
                              fontSize: 11,
                              color: line.customImageUrls.isNotEmpty ? AppColors.success : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      children: [
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline),
                              onPressed: () => cart.updateQuantity(line.lineId, line.quantity - 1),
                            ),
                            Text('${line.quantity}'),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline),
                              onPressed: line.quantity < line.product.stockCount
                                  ? () => cart.updateQuantity(line.lineId, line.quantity + 1)
                                  : null,
                            ),
                          ],
                        ),
                        TextButton(
                          onPressed: () => cart.remove(line.lineId),
                          style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 0)),
                          child: const Text('Remove', style: TextStyle(color: AppColors.error, fontSize: 12)),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
      bottomNavigationBar: cart.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total', style: TextStyle(fontSize: 16)),
                        Text('₹${cart.total.toStringAsFixed(0)}',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.primary)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    PrimaryButton(label: 'Proceed to Checkout', onPressed: () => context.push('/checkout')),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => context.go('/shop'),
                      icon: const Icon(Icons.add_shopping_cart_outlined),
                      label: const Text('Add More Items'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
