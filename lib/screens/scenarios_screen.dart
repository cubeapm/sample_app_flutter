import 'dart:io';

import 'package:flutter/material.dart';

import '../scenarios.dart';
import 'common.dart';

class ScenariosScreen extends StatefulWidget {
  const ScenariosScreen({super.key});

  @override
  State<ScenariosScreen> createState() => _ScenariosScreenState();
}

class _ScenariosScreenState extends State<ScenariosScreen> {
  final _results = <String, String>{};

  Future<void> _run(String id) async {
    setState(() => _results[id] = 'Running...');
    final outcome = await runScenario(id);
    if (mounted) setState(() => _results[id] = outcome);
  }

  @override
  Widget build(BuildContext context) {
    final shown = [
      for (final s in scenarios)
        if (!s.androidOnly || Platform.isAndroid) s,
    ];
    return ListView(
      children: [
        const ScreenTitle('Scenarios'),
        for (final s in shown)
          testId(
            'scenario-${s.id}',
            ListTile(title: Text(s.title), subtitle: Text(_results[s.id] ?? s.details), onTap: () => _run(s.id)),
          ),
      ],
    );
  }
}
