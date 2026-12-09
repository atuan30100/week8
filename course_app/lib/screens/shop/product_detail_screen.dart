import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/app_theme.dart';
import '../../models/product.dart';
import '../../providers/shop_provider.dart';

class ProductDetailScreen extends ConsumerWidget {
  const ProductDetailScreen({super.key, required this.product});
  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorite = ref.watch(favoriteProvider).contains(product.id);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text('Product Details', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            onPressed: () {
              final next = {...ref.read(favoriteProvider)};
              favorite ? next.remove(product.id) : next.add(product.id);
              ref.read(favoriteProvider.notifier).state = next;
            },
            icon: Icon(favorite ? Icons.favorite : Icons.favorite_border, color: favorite ? Colors.redAccent : AppColors.ink),
          ),
        ],
      ),
      body: Column(children: [
        Expanded(child: ListView(padding: const EdgeInsets.all(18), children: [
          ClipRRect(borderRadius: BorderRadius.circular(20), child: AspectRatio(aspectRatio: 1.15, child: Image.network(product.imageUrl, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFFEAEAF2), child: Icon(Icons.devices_other, size: 70, color: AppColors.primary))))),
          const SizedBox(height: 18),
          Text(product.category.toUpperCase(), style: const TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
          const SizedBox(height: 6),
          Text(product.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Row(children: [const Icon(Icons.star_rounded, color: Color(0xFFFFB21A), size: 18), Text('${product.rating}', style: const TextStyle(fontWeight: FontWeight.w700)), const Spacer(), Text('\$${product.price.toStringAsFixed(0)}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800))]),
          const SizedBox(height: 20),
          const Text('Description', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(product.description, style: const TextStyle(color: AppColors.muted, height: 1.6)),
          const SizedBox(height: 20),
          const Text('Color', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          const Row(children: [
            CircleAvatar(radius: 15, backgroundColor: AppColors.primary),
            SizedBox(width: 8),
            CircleAvatar(radius: 15, backgroundColor: Color(0xFF252746)),
            SizedBox(width: 8),
            CircleAvatar(radius: 15, backgroundColor: Color(0xFFE1A64B)),
          ]),
        ])),
        Container(padding: const EdgeInsets.fromLTRB(18, 12, 18, 18), color: Colors.white, child: SizedBox(height: 52, width: double.infinity, child: FilledButton.icon(onPressed: () {
          final cart = {...ref.read(cartProvider)};
          cart.update(product.id, (value) => value + 1, ifAbsent: () => 1);
          ref.read(cartProvider.notifier).state = cart;
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Added to cart')));
        }, icon: const Icon(Icons.shopping_bag_outlined), label: const Text('Add to cart', style: TextStyle(fontWeight: FontWeight.w800))))),
      ]),
    );
  }
}
