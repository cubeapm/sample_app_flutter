import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'config.dart';

class Product {
  const Product({required this.id, required this.name, required this.price, required this.description});

  Product.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      name = json['name'] as String,
      price = (json['price'] as num).toDouble(),
      description = json['description'] as String;

  final int id;
  final String name;
  final double price;
  final String description;

  @override
  bool operator ==(Object other) => other is Product && other.id == id;

  @override
  int get hashCode => id;
}

class Order {
  Order.fromJson(Map<String, dynamic> json)
    : orderId = json['orderId'] as String,
      amount = (json['amount'] as num).toDouble();

  final String orderId;
  final double amount;
}

/// The backend answered with a non-2xx status.
class ApiError implements Exception {
  ApiError(this.status, this.message);

  final int status;
  final String message;

  @override
  String toString() => 'HTTP $status: $message';
}

/// HTTP client for the backend, built on dart:io's HttpClient.
class Api {
  // A short timeout so the "timeout" scenario fails quickly.
  static const _timeout = Duration(seconds: 5);

  static final _client = HttpClient();

  static Future<List<Product>> products() async {
    final list = await _send('GET', '$backendUrl/products') as List<dynamic>;
    return [for (final json in list) Product.fromJson(json as Map<String, dynamic>)];
  }

  static Future<Product> product(int id) async =>
      Product.fromJson(await _send('GET', '$backendUrl/products/$id') as Map<String, dynamic>);

  static Future<Order> checkout(Map<Product, int> cart) async {
    final body = {
      'items': [
        for (final MapEntry(key: product, value: quantity) in cart.entries)
          {'productId': product.id, 'quantity': quantity},
      ],
    };
    return Order.fromJson(await _send('POST', '$backendUrl/checkout', body: body) as Map<String, dynamic>);
  }

  /// GET a path on the backend, e.g. "/status/500".
  static Future<Object?> backend(String path) => _send('GET', backendUrl + path);

  /// GET any URL.
  static Future<Object?> get(String url) => _send('GET', url);

  static Future<Object?> _send(String method, String url, {Object? body}) async {
    HttpClientRequest? request;
    try {
      return await () async {
        final req = request = await _client.openUrl(method, Uri.parse(url));
        if (body != null) {
          req.headers.contentType = ContentType.json;
          req.write(jsonEncode(body));
        }
        final response = await req.close();
        final text = await utf8.decodeStream(response);
        if (response.statusCode < 200 || response.statusCode >= 300) {
          var message = text;
          try {
            message = (jsonDecode(text) as Map<String, dynamic>)['error'] as String? ?? text;
          } catch (_) {}
          throw ApiError(response.statusCode, message);
        }
        return jsonDecode(text);
      }().timeout(_timeout);
    } on TimeoutException {
      request?.abort();
      throw TimeoutException('timed out after ${_timeout.inMilliseconds} ms');
    }
  }
}
