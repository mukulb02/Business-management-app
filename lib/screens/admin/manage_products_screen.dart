import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../providers/product_provider.dart';
import '../../models/product.dart';
import '../../utils/theme.dart';

class ManageProductsScreen extends StatelessWidget {
  const ManageProductsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final productProvider = context.read<ProductProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Manage Products')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/admin/product/new'),
        icon: const Icon(Icons.add),
        label: const Text('Add Product'),
      ),
      body: StreamBuilder<List<Product>>(
        stream: productProvider.adminProductsStream(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final products = snapshot.data!;
          if (products.isEmpty) return const Center(child: Text('No products yet — tap + to add one'));
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
            itemCount: products.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final product = products[i];
              return Card(
                child: ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: product.imageUrls.isNotEmpty
                          ? CachedNetworkImage(imageUrl: product.imageUrls.first, fit: BoxFit.cover)
                          : Container(color: Colors.grey.shade200, child: const Icon(Icons.image_outlined)),
                    ),
                  ),
                  title: Text(product.name),
                  subtitle: Text('₹${product.effectivePrice.toStringAsFixed(0)} • Stock: ${product.stockCount} • '
                      '${product.isActive ? "Visible" : "Hidden"}'),
                  trailing: Icon(
                    product.isActive ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    color: product.isActive ? AppColors.success : AppColors.textSecondary,
                  ),
                  onTap: () => context.push('/admin/product/${product.id}/edit'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
