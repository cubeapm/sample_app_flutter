import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:newrelic_mobile/newrelic_mobile.dart';

import 'api.dart';
import 'host.dart';
import 'log.dart';
import 'shop.dart';

/// Everything the app can be asked to do on purpose, to show how each case
/// looks in CubeAPM. Each scenario can be run from the Scenarios tab or with a
/// deep link: `cubeshop-flutter://scenario/<id>` (see README).
class Scenario {
  const Scenario(this.id, this.title, this.details, {this.androidOnly = false});

  final String id;
  final String title;
  final String details;
  final bool androidOnly;
}

const scenarios = [
  Scenario('http-success', 'Successful request', 'GET /products: 200.'),
  Scenario('http-not-found', 'Not found', 'GET /products/999: 404.'),
  Scenario('http-server-error', 'Server error', 'GET /status/500: 500.'),
  Scenario('http-slow', 'Slow request', 'GET /delay/3000: 200 after 3 s.'),
  Scenario('http-timeout', 'Timeout', 'GET /delay/15000; the app gives up after 5 s.'),
  Scenario('http-unreachable', 'Unreachable host', 'GET https://unreachable.invalid: DNS fails.'),
  Scenario('checkout-success', 'Checkout', 'Buys Espresso Beans: backend calls payments.'),
  Scenario('checkout-failure', 'Failed checkout', 'Buys the sold-out mug: 409, handled error.'),
  Scenario('sign-in', 'Sign in', 'Signs in as demo-user.'),
  Scenario('logs', 'Logs', 'Writes one log at each level.'),
  Scenario('handled-exception', 'Handled error', 'Catches a FormatException from int.parse.'),
  Scenario('unhandled-error', 'Unhandled Dart error', 'Throws an uncaught error. Flutter keeps the app running.'),
  Scenario('crash', 'Crash', 'Crashes in native code. The report is sent on the next launch.'),
  Scenario('anr', 'ANR', 'Blocks the main thread for 30 s. Tap the screen, then choose Close app.', androidOnly: true),
];

Scenario? findScenario(String id) => scenarios.where((s) => s.id == id).firstOrNull;

/// Runs a scenario and returns a short description of what happened.
Future<String> runScenario(String id) async {
  log('running scenario $id');
  switch (id) {
    case 'http-success':
      return _request(() async => 'Got ${(await Api.products()).length} products');
    case 'http-not-found':
      return _request(() async => (await Api.product(999)).name);
    case 'http-server-error':
      return _request(() async => jsonEncode(await Api.backend('/status/500')));
    case 'http-slow':
      return _request(() async => jsonEncode(await Api.backend('/delay/3000')));
    case 'http-timeout':
      return _request(() async => jsonEncode(await Api.backend('/delay/15000')));
    case 'http-unreachable':
      return _request(() async => jsonEncode(await Api.get('https://unreachable.invalid/')));
    case 'checkout-success':
      return _checkout(1);
    case 'checkout-failure':
      return _checkout(4);
    case 'sign-in':
      shop.signIn('demo-user');
      return 'Signed in as demo-user';
    case 'logs':
      log('debug log from the logs scenario', LogLevel.debug);
      log('info log from the logs scenario', LogLevel.info);
      log('warning log from the logs scenario', LogLevel.warning);
      log('error log from the logs scenario', LogLevel.error);
      // lib/log.dart sends the logs above. To add attributes of your own, use
      // the agent's logAttributes. The level's key differs by platform.
      NewrelicMobile.instance.logAttributes({
        Platform.isAndroid ? 'level' : 'logLevel': 'INFO',
        'message': 'log with attributes',
        'scenario': 'logs',
        'attempt': 1,
      });
      return 'Wrote 5 logs';
    case 'handled-exception':
      try {
        int.parse('not a number');
        return 'No error';
      } on FormatException catch (e, stack) {
        log('could not parse quantity: $e', LogLevel.warning);
        NewrelicMobile.instance.recordError(e, stack, attributes: {'input': 'not a number'});
        return 'Caught ${e.runtimeType}';
      }
    case 'unhandled-error':
      // Thrown outside this call, like a real bug in a tap handler.
      Timer.run(() => throw StateError('Sample unhandled error from the unhandled-error scenario'));
      return 'Threw an uncaught error';
    case 'crash':
      await Host.crash();
      return 'Crashing';
    case 'anr':
      await Host.anr();
      return 'Main thread blocked for 30 s';
    default:
      return 'Unknown scenario $id';
  }
}

Future<String> _request(Future<String> Function() block) async {
  try {
    return await block();
  } catch (e) {
    log('request failed: $e', LogLevel.warning);
    return 'Failed: ${e is TimeoutException ? e.message : e}';
  }
}

Future<String> _checkout(int productId) => _request(() async {
  shop.clearCart();
  shop.add(await Api.product(productId));
  final order = await shop.checkout();
  return order != null ? 'Order ${order.orderId} placed' : 'Checkout failed';
});
