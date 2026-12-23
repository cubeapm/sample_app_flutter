import 'package:flutter/material.dart';

import '../api.dart';
import '../shop.dart';
import 'common.dart';

class ProductsScreen extends StatelessWidget {
  const ProductsScreen({super.key, required this.onOpen});

  final void Function(Product product) onOpen;

  @override
  Widget build(BuildContext context) => Loading<List<Product>>(
    load: Api.products,
    builder: (products) => ListView(
      children: [
        for (final product in products)
          testId(
            'product-${product.id}',
            ListTile(
              title: Text(product.name),
              subtitle: Text(product.description),
              trailing: Text(price(product.price)),
              onTap: () => onOpen(product),
            ),
          ),
      ],
    ),
  );
}

class ProductScreen extends StatelessWidget {
  const ProductScreen({super.key, required this.id, required this.onBack});

  final int id;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => ListView(
    children: [
      Align(
        alignment: Alignment.centerLeft,
        child: testId('back', TextButton(onPressed: onBack, child: const Text('‹ Products'))),
      ),
      Loading<Product>(
        load: () => Api.product(id),
        builder: (product) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenTitle(product.name),
            Padded(Text(product.description)),
            Padded(Text(price(product.price), style: Theme.of(context).textTheme.titleMedium)),
            Padded(
              testId('add-to-cart', FilledButton(onPressed: () => shop.add(product), child: const Text('Add to cart'))),
            ),
          ],
        ),
      ),
    ],
  );
}

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  String? _status;
  bool _busy = false;

  Future<void> _checkout() async {
    setState(() => _busy = true);
    final order = await shop.checkout();
    if (!mounted) return;
    setState(() {
      _status = order != null ? 'Order ${order.orderId} placed.' : 'Checkout failed. Try again later.';
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: shop,
    builder: (context, _) {
      final items = shop.cart.entries.toList()..sort((a, b) => a.key.id.compareTo(b.key.id));
      return ListView(
        children: [
          const ScreenTitle('Cart'),
          if (items.isEmpty) const Padded(Text('Your cart is empty.')),
          for (final MapEntry(key: product, value: quantity) in items)
            ListTile(
              title: Text('$quantity × ${product.name}'),
              subtitle: Text(price(product.price * quantity)),
              trailing: TextButton(onPressed: () => shop.remove(product), child: const Text('Remove')),
            ),
          if (items.isNotEmpty) ...[
            Padded(Text('Total ${price(shop.cartTotal)}', style: Theme.of(context).textTheme.titleMedium)),
            Padded(
              Align(
                alignment: Alignment.centerLeft,
                child: testId(
                  'checkout',
                  FilledButton(onPressed: _busy ? null : _checkout, child: const Text('Check out')),
                ),
              ),
            ),
          ],
          if (_status != null) testId('checkout-status', Padded(Text(_status!))),
        ],
      );
    },
  );
}

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _username = TextEditingController();

  @override
  void dispose() {
    _username.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([shop, _username]),
    builder: (context, _) {
      final trimmed = _username.text.trim();
      return ListView(
        children: [
          const ScreenTitle('Account'),
          if (shop.user != null) ...[
            Padded(Text('Signed in as ${shop.user}')),
            Padded(
              Align(
                alignment: Alignment.centerLeft,
                child: testId('sign-out', FilledButton(onPressed: shop.signOut, child: const Text('Sign out'))),
              ),
            ),
          ] else ...[
            Padded(
              testId(
                'username',
                TextField(
                  controller: _username,
                  autocorrect: false,
                  textCapitalization: TextCapitalization.none,
                  decoration: const InputDecoration(labelText: 'Username', border: OutlineInputBorder()),
                ),
              ),
            ),
            Padded(
              Align(
                alignment: Alignment.centerLeft,
                child: testId(
                  'sign-in',
                  FilledButton(
                    onPressed: trimmed.isEmpty ? null : () => shop.signIn(trimmed),
                    child: const Text('Sign in'),
                  ),
                ),
              ),
            ),
          ],
        ],
      );
    },
  );
}
