import 'package:flutter/widgets.dart';

import 'app_name.dart';

void main() => runApp(const IChingApp());

/// Placeholder until Phase 2: an empty sheet with the name of the app.
class IChingApp extends StatelessWidget {
  const IChingApp({super.key});

  static const Color _paper = Color(0xFFF7F3EA);
  static const Color _ink = Color(0xFF1C1B19);

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      title: appName,
      color: _paper,
      debugShowCheckedModeBanner: false,
      builder: (context, _) => const ColoredBox(
        color: _paper,
        child: SafeArea(
          child: Center(
            child: Text(
              appName,
              textAlign: TextAlign.center,
              style: TextStyle(color: _ink, fontSize: 28),
            ),
          ),
        ),
      ),
    );
  }
}
