import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/product.dart';

final productsProvider = Provider<List<Product>>((ref) => const [
  Product(id: 'p1', name: 'VR Headset Pro', category: 'Devices', price: 299, rating: 4.8, imageUrl: 'https://images.unsplash.com/photo-1622979135225-d2ba269cf1ac?w=800', description: 'Immersive virtual reality headset with crisp visuals and comfortable controls.'),
  Product(id: 'p2', name: 'Creative Speaker', category: 'Audio', price: 149, rating: 4.7, imageUrl: 'https://images.unsplash.com/photo-1608043152269-423dbba4e7e1?w=800', description: 'A compact wireless speaker with clear sound and a modern fabric finish.'),
  Product(id: 'p3', name: 'Smart Lamp', category: 'Lifestyle', price: 89, rating: 4.6, imageUrl: 'https://images.unsplash.com/photo-1507473885765-e6ed057f782c?w=800', description: 'Touch-controlled ambient lamp for focused work and relaxing spaces.'),
  Product(id: 'p4', name: 'Portable Camera', category: 'Photography', price: 450, rating: 4.9, imageUrl: 'https://images.unsplash.com/photo-1516035069371-29a1b244cc32?w=800', description: 'A lightweight camera for beautiful photos and smooth everyday recording.'),
]);

final cartProvider = StateProvider<Map<String, int>>((ref) => {});
final favoriteProvider = StateProvider<Set<String>>((ref) => {});
final shopSearchProvider = StateProvider<String>((ref) => '');

final filteredProductsProvider = Provider<List<Product>>((ref) {
  final query = ref.watch(shopSearchProvider).trim().toLowerCase();
  final products = ref.watch(productsProvider);
  if (query.isEmpty) return products;
  return products.where((product) =>
    product.name.toLowerCase().contains(query) ||
    product.category.toLowerCase().contains(query)).toList();
});
