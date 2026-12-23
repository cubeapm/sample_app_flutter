import 'package:flutter/material.dart';

import 'dart:io';

import 'package:flutter/semantics.dart';
import 'package:newrelic_mobile/config.dart';
import 'package:newrelic_mobile/newrelic_mobile.dart';
import 'package:newrelic_mobile/newrelic_navigation_observer.dart';

import 'config.dart';
import 'host.dart';
import 'log.dart';
import 'scenarios.dart';
import 'screens/common.dart';
import 'screens/scenarios_screen.dart';
import 'screens/shop_screens.dart';

void main() {
  // Android and iOS builds report as separate apps, each with its own token.
  final appToken = Platform.isIOS ? newRelicIosAppToken : newRelicAndroidAppToken;
  if (appToken.isEmpty || newRelicCollectorAddress.isEmpty) {
    _run();
    return log('New Relic is not configured: see .env.example', LogLevel.warning);
  }
  final config = Config(
    accessToken: appToken,
    // Send everything (data and crash reports) to CubeAPM.
    collectorAddress: newRelicCollectorAddress,
    crashCollectorAddress: newRelicCollectorAddress,
    // lib/log.dart sends the app's logs with their levels. With this on, the
    // agent would also send every print() line as an info log.
    printStatementAsEventsEnabled: false,
  );
  // Starts the agent, then the app in a zone that reports uncaught Dart errors.
  NewrelicMobile.instance.start(config, _run);
}

void _run() {
  WidgetsFlutterBinding.ensureInitialized();
  // Keeps the test ids (see AGENTS.md) visible to UI automation tools.
  SemanticsBinding.instance.ensureSemantics();
  runApp(const CubeShopApp());
}

class CubeShopApp extends StatelessWidget {
  const CubeShopApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'CubeShop',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: const Color(0xFF4F46E5)),
    // Records a breadcrumb for each route pushed or popped.
    navigatorObservers: [NewRelicNavigationObserver()],
    home: const HomeScreen(),
  );
}

const _tabs = [('products', 'Shop'), ('cart', 'Cart'), ('account', 'Account'), ('scenarios', 'Scenarios')];

/// Tabs and deep link handling.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _tab = 'products';
  int? _productId;
  String? _deepLinkResult;

  @override
  void initState() {
    super.initState();
    // cubeshop-flutter://scenario/<id> runs a scenario and shows the outcome.
    Host.onScenario((id) async {
      final scenario = findScenario(id);
      if (scenario == null) return;
      final outcome = await runScenario(id);
      if (mounted) setState(() => _deepLinkResult = '${scenario.title}: $outcome');
    });
  }

  @override
  Widget build(BuildContext context) {
    final Widget screen = switch (_tab) {
      'products' when _productId != null => ProductScreen(
        key: ValueKey(_productId),
        id: _productId!,
        onBack: () => setState(() => _productId = null),
      ),
      'products' => ProductsScreen(onOpen: (p) => setState(() => _productId = p.id)),
      'cart' => const CartScreen(),
      'account' => const AccountScreen(),
      _ => const ScenariosScreen(),
    };
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: screen),
            if (_deepLinkResult != null)
              testId(
                'deep-link-result',
                Card(
                  margin: const EdgeInsets.all(16),
                  child: ListTile(title: Text(_deepLinkResult!), onTap: () => setState(() => _deepLinkResult = null)),
                ),
              ),
            const Divider(height: 1),
            Row(
              children: [
                for (final (id, label) in _tabs)
                  Expanded(
                    child: testId(
                      'tab-$id',
                      TextButton(
                        onPressed: () => setState(() => _tab = id),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            label,
                            style: TextStyle(
                              fontWeight: _tab == id ? FontWeight.w700 : FontWeight.w400,
                              color: _tab == id ? null : Colors.black54,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
