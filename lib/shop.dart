import 'package:flutter/foundation.dart';
import 'package:newrelic_mobile/newrelic_mobile.dart';

import 'api.dart';
import 'log.dart';

/// Checkout was rejected, e.g. because an item is out of stock.
class CheckoutError implements Exception {
  CheckoutError(this.apiError);

  final ApiError apiError;

  @override
  String toString() => 'checkout failed: $apiError';
}

/// App-wide state: who is signed in and what is in the cart.
class Shop extends ChangeNotifier {
  String? user;
  final cart = <Product, int>{};

  double get cartTotal {
    var total = 0.0;
    cart.forEach((product, quantity) => total += product.price * quantity);
    return total;
  }

  void signIn(String username) {
    user = username;
    notifyListeners();
    log('signed in as $username');
    NewrelicMobile.instance.setUserId(username);
  }

  void signOut() {
    log('signed out');
    NewrelicMobile.instance.setUserId('');
    user = null;
    notifyListeners();
  }

  void add(Product product) {
    cart[product] = (cart[product] ?? 0) + 1;
    notifyListeners();
    log('added ${product.name} to cart');
    NewrelicMobile.instance.recordBreadcrumb(
      'addToCart',
      eventAttributes: {'productId': product.id, 'productName': product.name},
    );
  }

  void remove(Product product) {
    cart.remove(product);
    notifyListeners();
  }

  void clearCart() {
    cart.clear();
    notifyListeners();
  }

  /// Places an order for everything in the cart. Returns the order, or null if
  /// the backend rejected it (the reason is logged).
  Future<Order?> checkout() async {
    log('checkout started: ${cart.length} items, total $cartTotal');
    try {
      final order = await Api.checkout(cart);
      NewrelicMobile.instance.recordCustomEvent(
        'Purchase',
        eventAttributes: {
          'orderId': order.orderId,
          'amount': order.amount,
          'items': cart.values.fold(0, (sum, quantity) => sum + quantity),
        },
      );
      clearCart();
      log('order ${order.orderId} placed');
      return order;
    } on ApiError catch (e, stack) {
      final error = CheckoutError(e);
      log('$error', LogLevel.error);
      NewrelicMobile.instance.recordError(error, stack, attributes: {'status': e.status, 'cartTotal': cartTotal});
      return null;
    }
  }
}

final shop = Shop();
