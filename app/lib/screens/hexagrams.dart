import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';
import 'package:iching_core/iching_core.dart';

import '../language.dart';
import '../theme.dart';
import '../widgets/controls.dart';
import '../widgets/hexagram.dart';
import '../widgets/passage.dart';
import '../widgets/sheet.dart';

/// The 64 hexagrams in the order of King Wen.
class HexagramsScreen extends StatelessWidget {
  /// The list, to read.
  const HexagramsScreen({super.key}) : _choosing = false;

  /// The list, to choose one: the page closes with its number, or with
  /// [anyHexagram].
  const HexagramsScreen.choose({super.key}) : _choosing = true;

  /// The answer of who wants no hexagram in particular.
  static const int anyHexagram = 0;

  final bool _choosing;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final texts = Texts.of(context);
    return Sheet(
      children: [
        const SizedBox(height: 14),
        PageTitle(
          texts.phrases(
            _choosing ? Phrase.chooseHexagram : Phrase.allHexagrams,
          ),
        ),
        const SizedBox(height: 20),
        if (_choosing)
          TextAction(
            texts.phrases(Phrase.anyHexagram),
            size: 21,
            onPressed: () => Navigator.pop(context, anyHexagram),
          ),
        for (final hexagram in Hexagram.all)
          Press(
            onPressed: () => _choosing
                ? Navigator.pop(context, hexagram.number)
                : Navigator.push(
                    context,
                    SheetRoute<void>((_) => HexagramScreen(hexagram)),
                  ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  ExcludeSemantics(child: SmallHexagram(hexagram.pattern)),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Text(
                      nameOf(hexagram, texts),
                      style: ink.text(
                        21,
                        height: 1.2,
                        // Until Phase 4, those with a text stand out.
                        color: texts.hexagrams.containsKey(hexagram.number)
                            ? ink.ink
                            : ink.soft,
                      ),
                    ),
                  ),
                  ExcludeSemantics(
                    // An ornament here: the name has the room.
                    child: MediaQuery.withNoTextScaling(
                      child: Text(
                        hexagram.chinese,
                        style: ink.chinese(24, height: 1.2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Everything about one hexagram, to read without a consultation.
class HexagramScreen extends StatelessWidget {
  /// The page of [hexagram].
  const HexagramScreen(this.hexagram, {super.key});

  /// Which one.
  final Hexagram hexagram;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final phrases = texts.phrases;
    final text = texts.hexagrams[hexagram.number];
    return Sheet(
      children: [
        const SizedBox(height: 8),
        HexagramHeading(hexagram: hexagram, lines: stableLines(hexagram)),
        const SizedBox(height: 22),
        if (text != null) Paragraph(text.essence.text),
        const SizedBox(height: 14),
        HexagramBody(hexagram),
        const SizedBox(height: 16),
        const Rule(),
        for (var line = 1; line <= lineCount; line++)
          FoldingSection(
            title: phrases(Phrase.line, {'n': line}),
            children: [LinePassage(hexagram, line)],
          ),
        if (hexagram.number <= 2)
          FoldingSection(
            title: phrases(Phrase.allLines),
            children: [LinePassage(hexagram, null)],
          ),
        FoldingSection(
          title: phrases(Phrase.trigrams),
          children: [TrigramPair(hexagram)],
        ),
        const SizedBox(height: 14),
        if (text != null) ReflectionQuestions(text.questions),
      ],
    );
  }
}
