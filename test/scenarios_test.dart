import 'dart:io';

import 'package:cubeshop/scenarios.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('scenario ids are unique', () {
    final ids = [for (final s in scenarios) s.id];
    expect(ids.toSet().length, ids.length);
  });

  // iOS scripts run scenarios through Darwin notifications, which the app must
  // register one by one (ios/Runner/AppDelegate.swift).
  test('the iOS app listens for every scenario', () {
    final swift = File('ios/Runner/AppDelegate.swift').readAsStringSync();
    final list = RegExp(r'static let scenarioIds = \[([^\]]*)\]').firstMatch(swift)?.group(1) ?? '';
    final swiftIds = [for (final m in RegExp(r'"([\w-]+)"').allMatches(list)) m.group(1)!]..sort();
    final ids = [
      for (final s in scenarios)
        if (!s.androidOnly) s.id,
    ]..sort();
    expect(swiftIds, ids);
  });
}
