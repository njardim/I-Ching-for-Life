import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';
import 'package:iching_core/iching_core.dart';

import '../app.dart';
import '../language.dart';
import '../paint/baked.dart';
import '../paint/coin.dart';
import '../theme.dart';
import 'hexagram.dart';
import 'passage.dart';
import 'rendering_text.dart';
import 'sheet.dart';

/// The two sides of the coin, each with its name and what it counts.
class CoinSides extends StatelessWidget {
  /// Both sides.
  const CoinSides({super.key});

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final phrases = Texts.of(context).phrases;
    Widget side(CoinFace face, Phrase name, Phrase marks) => Expanded(
      child: MergeSemantics(
        child: Column(
          children: [
            SizedBox.square(
              dimension: 112,
              child: CustomPaint(
                painter: CoinShadowPainter(ink),
                child: Baked(painter: CoinPainter(face)),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              phrases(name),
              textAlign: TextAlign.center,
              style: ink.text(20, strong: true, height: 1.2),
            ),
            Text(
              phrases(marks),
              textAlign: TextAlign.center,
              style: ink.text(17, color: ink.soft, height: 1.25),
            ),
          ],
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      // Half a small phone holds the longest word up to this size.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.8,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            side(CoinFace.yin, Phrase.yinSide, Phrase.yinSideMarks),
            const SizedBox(width: 14),
            side(CoinFace.yang, Phrase.yangSide, Phrase.yangSideMarks),
          ],
        ),
      ),
    );
  }
}

/// The four sums: three coins, the number and the line it gives.
class LineValues extends StatefulWidget {
  /// From 6 to 9.
  const LineValues({super.key});

  @override
  State<LineValues> createState() => _LineValuesState();
}

class _LineValuesState extends State<LineValues> {
  // Twelve coins, but only two pictures to make.
  final CoinPictures _pictures = CoinPictures();

  @override
  void dispose() {
    _pictures.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final phrases = Texts.of(context).phrases;
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    return Column(
      children: [
        for (final value in LineValue.values)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: _row(value, ink, phrases, pixelRatio),
          ),
      ],
    );
  }

  Widget _row(LineValue value, Ink ink, Phrases phrases, double pixelRatio) {
    // A line of value 6 has no yang coin, and each step up has one more.
    final yang = value.number - 2 * coinsPerThrow;
    final faces = [
      for (var i = 0; i < coinsPerThrow; i++)
        i < coinsPerThrow - yang ? CoinFace.yin : CoinFace.yang,
    ];
    final [a, b, c] = [for (final face in faces) face.points];
    final name = Text(
      phrases(phraseOf(value)),
      style: ink.text(17, color: ink.soft, height: 1.25),
    );
    // With large letters the words need the whole width.
    final large = MediaQuery.textScalerOf(context).scale(17) > 24;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CustomPaint(
                size: const Size(112, 36),
                painter: _CoinRowPainter(faces, _pictures, pixelRatio, ink),
              ),
              const SizedBox(width: 14),
              Text(
                '${value.number}',
                semanticsLabel: phrases(Phrase.sum, {
                  'a': a,
                  'b': b,
                  'c': c,
                  'sum': value.number,
                }),
                style: ink.text(29, height: 1.1),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 26,
                      width: 150,
                      child: LineFigure(value, number: value.number - 5),
                    ),
                    if (!large) name,
                  ],
                ),
              ),
            ],
          ),
          if (large) name,
        ],
      ),
    );
  }
}

/// The eight trigrams in the order of the family: the father and the three
/// sons, the mother and the three daughters.
class EightTrigrams extends StatelessWidget {
  /// All eight.
  const EightTrigrams({super.key});

  static const List<Trigram> _family = [
    ...[Trigram.heaven, Trigram.thunder, Trigram.water, Trigram.mountain],
    ...[Trigram.earth, Trigram.wind, Trigram.fire, Trigram.lake],
  ];

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final trigram in _family)
        Padding(
          padding: const EdgeInsets.only(top: 18),
          child: TrigramEntry(trigram),
        ),
    ],
  );
}

/// Hexagram 63, the only one with every line in its own place, with the number
/// of each place beside it.
class LinePlaces extends StatelessWidget {
  /// From 6, at the top, to 1.
  const LinePlaces({super.key});

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final phrases = Texts.of(context).phrases;
    final lines = stableLines(Hexagram.byNumber(63));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var place = lineCount; place >= 1; place--)
            Semantics(
              label:
                  '${phrases(Phrase.line, {'n': place})}, '
                  '${phrases(phraseOf(lines[place - 1]))}',
              excludeSemantics: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 34,
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1.4,
                      child: Text(
                        '$place',
                        style: ink.text(20, color: ink.soft, height: 1.2),
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 34,
                    width: 190,
                    child: LineFigure(lines[place - 1], number: place),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CoinRowPainter extends CustomPainter {
  _CoinRowPainter(this.faces, this.pictures, this.pixelRatio, this.ink);

  final List<CoinFace> faces;
  final CoinPictures pictures;
  final double pixelRatio;
  final Ink ink;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.height;
    final step = (size.width - side) / (faces.length - 1);
    for (final (i, face) in faces.indexed) {
      final centre = Offset(side / 2 + step * i, side / 2);
      paintCoinShadow(canvas, centre, side / 2, 0, 0, ink);
      pictures.draw(canvas, face, centre, side / 2, pixelRatio);
    }
  }

  @override
  bool shouldRepaint(_CoinRowPainter old) =>
      old.pixelRatio != pixelRatio || old.ink != ink;
}

/// One line in the Chinese, in our words and in those of each edition.
class SameLine extends StatelessWidget {
  /// Shows [line].
  const SameLine(this.line, {super.key});

  /// Which line, with the words of the editions.
  final ComparedLine line;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final texts = Texts.of(context);
    final ComparedLine(:hexagram, line: number, :words) = line;
    final style = ink.text(20, italic: true, height: 1.32);
    Widget version(String title, TextSpan words) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PartTitle(title),
          const SizedBox(height: 2),
          Text.rich(words),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        version(
          texts.phrases(Phrase.theChinese),
          TextSpan(
            style: ink.chinese(23),
            children: [
              spokenChinese(texts.classic[hexagram]!.lines[number - 1]),
            ],
          ),
        ),
        version(
          texts.phrases(Phrase.ourText),
          markedSpan(
            texts.hexagrams[hexagram]!.lines[number - 1].rendering,
            style,
          ),
        ),
        for (final edition in AppScope.of(context).editions)
          if (words[edition.id] case final words?)
            version(
              texts.editionWords[edition.id]!.name,
              markedSpan(
                words,
                style,
                locale: localeOfCode(edition.languageFor(texts.language)),
              ),
            ),
      ],
    );
  }
}
