import 'package:flutter/widgets.dart';

import '../language.dart';
import '../theme.dart';

/// The words of an edition without the marks of its second kind of letter.
String unmarked(String rendering) => rendering.replaceAll('_', '');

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
    return Text.rich(
      markedSpan(
        rendering,
        Ink.of(context).text(
          ours ? size : size * .82,
          italic: true,
          height: ours ? height : height + .06,
        ),
        locale: ours ? null : localeOfCode(texts.renderingLanguage),
      ),
    );
  }
}

/// What the reader must know of the edition in use. Nothing when the texts are
/// ours.
class EditionNote extends StatelessWidget {
  /// The note of the edition around it.
  const EditionNote({super.key});

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    return switch (Texts.of(context).edition) {
      null => const SizedBox.shrink(),
      final edition => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Text(edition.note, style: ink.text(16.5, color: ink.soft)),
      ),
    };
  }
}
