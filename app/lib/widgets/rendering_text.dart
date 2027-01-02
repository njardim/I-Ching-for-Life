import 'package:flutter/widgets.dart';

import '../language.dart';
import '../theme.dart';

/// The words or the name of an edition without the marks of its second kind of
/// letter.
String unmarked(String words) => words.replaceAll('_', '');

/// [rendering] in [style], with what is between two `_` in the other kind of
/// letter: upright among italics, and italic among the rest. With a [locale], a
/// screen reader says it in that language, if the phone has a voice for it.
TextSpan markedSpan(String rendering, TextStyle style, {Locale? locale}) {
  final other = TextStyle(
    fontStyle: style.fontStyle == FontStyle.italic
        ? FontStyle.normal
        : FontStyle.italic,
  );
  return TextSpan(
    style: style,
    children: [
      for (final (index, part) in unbroken(rendering).split('_').indexed)
        if (part.isNotEmpty)
          TextSpan(
            text: part,
            style: index.isOdd ? other : null,
            locale: locale,
          ),
    ],
  );
}

/// Words that get smaller rather than breaking one of them in two, which long
/// German ones would otherwise do on a small phone with large letters.
class WholeWords extends StatelessWidget {
  /// [words], at the size of [style] or as large as its longest word allows.
  const WholeWords(this.words, this.style, {this.locale, super.key});

  /// What to write, with the marks of an edition.
  final String words;

  /// How to write it.
  final TextStyle style;

  /// The language of the words, if it is not that of everything else.
  final Locale? locale;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // The phone may enlarge small letters more than large ones, so the size
      // is settled here, as it will be seen, and nothing enlarges it after.
      final size = MediaQuery.textScalerOf(context).scale(style.fontSize!);
      final bold = MediaQuery.boldTextOf(context) ? FontWeight.bold : null;
      final painter = TextPainter(
        text: markedSpan(
          words,
          style.copyWith(fontSize: size, fontWeight: bold),
        ),
        textDirection: Directionality.of(context),
      )..layout();
      final part = constraints.maxWidth / painter.minIntrinsicWidth;
      painter.dispose();
      return Text.rich(
        markedSpan(
          words,
          style.copyWith(fontSize: size * (part < 1 ? part * .98 : 1)),
          locale: locale,
        ),
        textScaler: TextScaler.noScaling,
      );
    },
  );
}

/// What the Chinese says, always in italics, in our words or in those of the
/// edition that the user reads.
class RenderingText extends StatelessWidget {
  /// Shows [rendering] with our letters of [size].
  const RenderingText(
    this.rendering, {
    required this.size,
    required this.height,
    super.key,
  });

  /// The words, with the marks of an edition.
  final String rendering;

  /// The size of the letters when the words are ours.
  final double size;

  /// The height of a line.
  final double height;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    // Ours are short. Others explain as they go, three or four times longer.
    final ours = texts.edition == null;
    return WholeWords(
      rendering,
      Ink.of(context).text(
        ours ? size : size * .82,
        italic: true,
        height: ours ? height : height + .06,
      ),
      locale: localeOfEdition(texts),
    );
  }
}
