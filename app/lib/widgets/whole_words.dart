import 'package:flutter/widgets.dart';

/// A name that gets smaller rather than breaking a word in two.
class WholeWords extends StatelessWidget {
  /// [name], at the size of [style] or as large as its longest word allows.
  const WholeWords(this.name, this.style, {super.key});

  /// What to write.
  final String name;

  /// How to write it.
  final TextStyle style;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // The phone may enlarge small letters more than large ones, so the size
      // is settled here, as it will be seen, and nothing enlarges it after.
      final size = MediaQuery.textScalerOf(context).scale(style.fontSize!);
      final bold = MediaQuery.boldTextOf(context) ? FontWeight.bold : null;
      final painter = TextPainter(
        text: TextSpan(
          text: name,
          style: style.copyWith(fontSize: size, fontWeight: bold),
        ),
        textDirection: Directionality.of(context),
      )..layout();
      final part = constraints.maxWidth / painter.minIntrinsicWidth;
      painter.dispose();
      return Text(
        name,
        style: style.copyWith(fontSize: size * (part < 1 ? part * .98 : 1)),
        textScaler: TextScaler.noScaling,
      );
    },
  );
}
