import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'host.dart';
import 'scenarios.dart';
import 'screens/common.dart';
import 'screens/scenarios_screen.dart';
import 'screens/shop_screens.dart';

void main() {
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
