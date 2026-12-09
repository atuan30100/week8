import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/app_theme.dart';
import '../../providers/shop_provider.dart';
import '../shop/product_detail_screen.dart';

class HomeMarketplaceScreen extends ConsumerWidget {
  const HomeMarketplaceScreen({super.key});

  static const categories = ['All', 'Devices', 'Audio', 'Lifestyle', 'Photography'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(filteredProductsProvider);
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      body: SafeArea(
        child: CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text('Good morning', style: TextStyle(color: AppColors.muted, fontSize: 12)),
                            SizedBox(height: 3),
                            Text('Robert Fox', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800))
                          ],
                        ),
                      ),
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(13)),
                        child: const Icon(Icons.notifications_none_rounded),
                      ),
                      const SizedBox(width: 9),
                      const CircleAvatar(radius: 21, backgroundColor: Color(0xFFE9EBF5), child: Icon(Icons.person_outline)),
                    ],
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    onChanged: (value) => ref.read(shopSearchProvider.notifier).state = value,
                    decoration: const InputDecoration(
                      hintText: 'Search products',
                      prefixIcon: Icon(Icons.search),
                      suffixIcon: Icon(Icons.tune_rounded),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    height: 168,
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF1B1C3A), Color(0xFF3D3F70)],
                      ),
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('New Collection', style: TextStyle(color: Color(0xFFAEB1FF), fontSize: 11, fontWeight: FontWeight.w700)),
                              SizedBox(height: 7),
                              Text('Discover\nmodern devices', style: TextStyle(color: Colors.white, fontSize: 20, height: 1.15, fontWeight: FontWeight.w800)),
                              SizedBox(height: 12),
                              Text('Shop now', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700))
                            ],
                          ),
                        ),
                        Container(
                          width: 125,
                          height: 125,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [const Color(0xFF6672FF).withValues(alpha: .75), const Color(0xFF252746)],
                            ),
                          ),
                          child: const Icon(Icons.headset, color: Colors.white, size: 86),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text('Categories', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: categories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) => ChoiceChip(
                        label: Text(categories[i]),
                        selected: i == 0,
                        onSelected: (_) {},
                        showCheckmark: false,
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(color: i == 0 ? Colors.white : AppColors.ink, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Row(
                    children: [
                      Expanded(child: Text('Popular', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                      Text('See all', style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w700))
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
            sliver: SliverGrid(
              delegate: SliverChildBuilderDelegate(
                (context, i) {
                  final product = products[i];
                  final favorite = ref.watch(favoriteProvider).contains(product.id);
                  return InkWell(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailScreen(product: product))),
                    child: Container(
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                  child: SizedBox(
                                    width: double.infinity,
                                    child: Image.network(
                                      product.imageUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFFEAEAF2), child: Icon(Icons.devices_other, size: 52, color: AppColors.primary)),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: InkWell(
                                    onTap: () {
                                      final next = {...ref.read(favoriteProvider)};
                                      favorite ? next.remove(product.id) : next.add(product.id);
                                      ref.read(favoriteProvider.notifier).state = next;
                                    },
                                    child: Container(
                                      width: 34,
                                      height: 34,
                                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                      child: Icon(favorite ? Icons.favorite : Icons.favorite_border, color: favorite ? Colors.redAccent : AppColors.ink, size: 18),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(product.category, style: const TextStyle(color: AppColors.muted, fontSize: 9)),
                                const SizedBox(height: 4),
                                Text(
                                  product.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                                ),
                                const SizedBox(height: 7),
                                Row(
                                  children: [
                                    Text('\$${product.price.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                                    const Spacer(),
                                    const Icon(Icons.star_rounded, color: Color(0xFFFFB21A), size: 14),
                                    Text('${product.rating}', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                childCount: products.length,
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: .70,
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
