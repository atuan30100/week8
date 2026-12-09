import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_theme.dart';
import '../../providers/payment_provider.dart';
import '../../providers/shop_provider.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final products = ref.watch(productsProvider);
    final items = products.where((product) => cart.containsKey(product.id)).toList();
    final total = items.fold<double>(
      0,
      (sum, product) => sum + product.price * (cart[product.id] ?? 1),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      appBar: AppBar(
        title: const Text('My Cart', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: const Color(0xFFF7F8FC),
      ),
      body: items.isEmpty
          ? const Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.shopping_bag_outlined,
                    size: 58, color: AppColors.primary),
                SizedBox(height: 12),
                Text('Your cart is empty',
                    style: TextStyle(fontWeight: FontWeight.w800)),
              ]),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(18),
                    children: [
                      for (final product in items)
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.network(product.imageUrl,
                                    width: 72, height: 72, fit: BoxFit.cover),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(product.name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800)),
                                    const SizedBox(height: 5),
                                    Text('\$${product.price.toStringAsFixed(0)}',
                                        style: const TextStyle(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.w700)),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () {
                                  final next = {...cart};
                                  final quantity = next[product.id] ?? 1;
                                  quantity <= 1
                                      ? next.remove(product.id)
                                      : next[product.id] = quantity - 1;
                                  ref.read(cartProvider.notifier).state = next;
                                },
                                icon: const Icon(Icons.remove_circle_outline),
                              ),
                              Text('${cart[product.id]}'),
                              IconButton(
                                onPressed: () {
                                  final next = {...cart};
                                  next[product.id] =
                                      (next[product.id] ?? 0) + 1;
                                  ref.read(cartProvider.notifier).state = next;
                                },
                                icon: const Icon(Icons.add_circle_outline,
                                    color: AppColors.primary),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                  color: Colors.white,
                  child: Column(
                    children: [
                      Row(children: [
                        const Expanded(
                            child: Text('Total',
                                style: TextStyle(
                                    fontWeight: FontWeight.w800, fontSize: 16))),
                        Text('\$${total.toStringAsFixed(0)}',
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w800)),
                      ]),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          onPressed: () => _showCheckout(context, ref, cart, total),
                          child: const Text('Checkout'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  void _showCheckout(BuildContext context, WidgetRef ref,
      Map<String, int> cart, double total) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (checkoutContext, setCheckoutState) {
          final cardNumber = TextEditingController();
          final expiry = TextEditingController();
          final cvv = TextEditingController();
          var processing = false;

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              18,
              20,
              20 + MediaQuery.viewInsetsOf(checkoutContext).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Confirm payment',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                TextField(
                  controller: cardNumber,
                  keyboardType: TextInputType.number,
                  maxLength: 19,
                  decoration: const InputDecoration(
                    labelText: 'Card number',
                    hintText: '4242 4242 4242 4242',
                  ),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: expiry,
                      maxLength: 5,
                      decoration: const InputDecoration(
                          labelText: 'Expiry', hintText: '12/30'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: cvv,
                      maxLength: 4,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          labelText: 'CVV', hintText: '123'),
                    ),
                  ),
                ]),
                const SizedBox(height: 14),
                Row(children: [
                  const Text('Total',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                  const Spacer(),
                  Text('\$${total.toStringAsFixed(0)}',
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary)),
                ]),
                const SizedBox(height: 14),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    onPressed: processing
                        ? null
                        : () async {
                            final digits = cardNumber.text
                                .replaceAll(RegExp(r'[^0-9]'), '');
                            if (digits.length < 13 ||
                                !expiry.text.contains('/') ||
                                cvv.text.length < 3) {
                              ScaffoldMessenger.of(checkoutContext).showSnackBar(
                                const SnackBar(
                                    content:
                                        Text('Vui lòng nhập thông tin thẻ hợp lệ')),
                              );
                              return;
                            }

                            setCheckoutState(() => processing = true);
                            await Future<void>.delayed(
                                const Duration(milliseconds: 650));
                            try {
                              final method =
                                  'Card •••• ${digits.substring(digits.length - 4)}';
                              await ref.read(paymentActionsProvider)
                                  .checkoutProducts(
                                items: cart,
                                amount: total,
                                method: method,
                              );
                              await ref
                                  .read(paymentActionsProvider)
                                  .addPaymentMethod(
                                brand: 'Card',
                                last4: digits.substring(digits.length - 4),
                              );
                              ref.read(cartProvider.notifier).state = {};
                              if (!sheetContext.mounted) return;
                              Navigator.pop(sheetContext);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('Thanh toán thành công')),
                              );
                            } catch (error) {
                              setCheckoutState(() => processing = false);
                              if (!checkoutContext.mounted) return;
                              ScaffoldMessenger.of(checkoutContext)
                                  .showSnackBar(SnackBar(
                                      content: Text(
                                          'Thanh toán thất bại: $error')));
                            }
                          },
                    child: Text(processing ? 'Đang xử lý...' : 'Pay now'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
