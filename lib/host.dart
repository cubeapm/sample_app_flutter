import 'package:flutter/services.dart';

/// The native side of the app (android/.../MainActivity.kt, ios/Runner/AppDelegate.swift).
/// It tells the app which scenario a deep link or a script asked for, and it
/// crashes or blocks the app natively, which Dart code cannot do.
class Host {
  static const _channel = MethodChannel('com.cubeapm.cubeshop.flutter/host');

  /// Calls [run] with the id of each scenario asked for from outside the app.
  static Future<void> onScenario(void Function(String id) run) async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'scenario') run(call.arguments as String);
    });
    // The app may have been launched with a deep link.
    final id = await _channel.invokeMethod<String>('initialScenario');
    if (id != null) run(id);
  }

  /// Crashes the app: throws on the main thread (Android), fatalError (iOS).
  static Future<void> crash() => _channel.invokeMethod('crash');

  /// Android only: blocks the main thread for 30 seconds.
  static Future<void> anr() => _channel.invokeMethod('anr');
}
