import 'package:flutter/material.dart';

String price(double value) => '\$${value.toStringAsFixed(2)}';

/// Gives a control a test id: an Android resource id and an iOS accessibility
/// identifier (see AGENTS.md), and a key for widget tests.
Widget testId(String id, Widget child) => Semantics(key: ValueKey(id), identifier: id, container: true, child: child);

/// Loads something once and shows a spinner, the content, or the error.
class Loading<T> extends StatefulWidget {
  const Loading({super.key, required this.load, required this.builder});

  final Future<T> Function() load;
  final Widget Function(T value) builder;

  @override
  State<Loading<T>> createState() => _LoadingState<T>();
}

class _LoadingState<T> extends State<Loading<T>> {
  late final Future<T> _future = widget.load();

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: _future,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Padded(Text('Could not load: ${snapshot.error}\nIs the backend running?'));
      }
      if (!snapshot.hasData) {
        return const Padding(
          padding: EdgeInsets.only(top: 40),
          child: Center(child: CircularProgressIndicator()),
        );
      }
      return widget.builder(snapshot.data as T);
    },
  );
}

class ScreenTitle extends StatelessWidget {
  const ScreenTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Text(text, style: Theme.of(context).textTheme.headlineMedium),
  );
}

class Padded extends StatelessWidget {
  const Padded(this.child, {super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.all(16), child: child);
}
