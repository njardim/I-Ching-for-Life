import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';
import 'package:iching_core/iching_core.dart';

import '../app.dart';
import '../language.dart';
import '../theme.dart';
import 'controls.dart';
import 'hexagram.dart';

/// "11, Free Flow", or the pinyin while the hexagram has no text.
String nameOf(Hexagram hexagram, Library texts) =>
    '${hexagram.number}, '
    '${texts.hexagrams[hexagram.number]?.name ?? hexagram.pinyin}';

/// One text of the classic in its three layers, always told apart: what the
/// Chinese says, in italics; what it means, upright; and the Chinese itself,
/// one tap away.
class PassageText extends StatefulWidget {
  /// The text of [place], such as `60.3` or `11.judgement`.
  const PassageText({
    required this.title,
    required this.place,
    required this.chinese,
    required this.rendering,
    this.essence = const [],
    this.large = false,
    super.key,
  });

  /// What it is.
  final String title;

  /// Its place, by which a note on the sources is found.
  final String place;

  /// The original.
  final String chinese;

  /// What the original says, or null while it is not written: then the
  /// Chinese shows at once.
  final String? rendering;

  /// The interpretation.
  final List<String> essence;

  /// Whether it is the text that prevails.
  final bool large;

  @override
  State<PassageText> createState() => _PassageTextState();
}

class _PassageTextState extends State<PassageText> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final texts = Texts.of(context);
    final phrases = texts.phrases;
    final note = AppScope.of(context).settings.sourceNotes
        ? texts.sourceNotes[widget.place]
        : null;
    final written = widget.rendering != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            widget.title,
            style: ink.text(
              18,
              color: widget.large ? ink.ink : ink.soft,
              strong: true,
            ),
          ),
        ),
        const SizedBox(height: 4),
        if (widget.rendering case final rendering?)
          Text(
            unbroken(rendering),
            style: widget.large
                ? ink.text(28, italic: true, height: 1.22)
                : ink.text(22, italic: true, height: 1.28),
          )
        else if (widget.large)
          Text(
            phrases(Phrase.notWritten),
            style: ink.text(18, color: ink.soft),
          ),
        if (_open || !written)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(widget.chinese, style: ink.chinese(23)),
          ),
        if (written)
          TextAction(
            phrases(_open ? Phrase.hideChinese : Phrase.showChinese),
            size: 16.5,
            expanded: _open,
            onPressed: () => setState(() => _open = !_open),
          ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${phrases(Phrase.sourceNote)}. ',
                    style: ink.text(16.5, color: ink.green, strong: true),
                  ),
                  TextSpan(text: note),
                ],
              ),
              style: ink.text(16.5, color: ink.soft),
            ),
          ),
        for (final paragraph in widget.essence) Paragraph(paragraph),
      ],
    );
  }
}

/// A paragraph of ours.
class Paragraph extends StatelessWidget {
  /// Shows [text].
  const Paragraph(this.text, {super.key});

  /// The paragraph.
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Text(
      unbroken(text),
      style: Ink.of(context).text(18.5, height: 1.45),
    ),
  );
}

/// The figure of a hexagram with its names beside it.
class HexagramHeading extends StatelessWidget {
  /// [hexagram], drawn with [lines].
  const HexagramHeading({
    required this.hexagram,
    required this.lines,
    this.small = false,
    this.onOpen,
    super.key,
  });

  /// Which one.
  final Hexagram hexagram;

  /// Its lines, bottom first.
  final List<LineValue> lines;

  /// Whether it stands inside another page.
  final bool small;

  /// Opens the page of the hexagram, by the figure or by words below it.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final texts = Texts.of(context);
    final text = texts.hexagrams[hexagram.number];
    final changing = lines.any((line) => line.isChanging);
    final scale = small ? .72 : 1.0;
    final heading = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: small ? 9 : 11,
          // For a screen reader the figure is something to read, line by line.
          // The words below it are what opens the page.
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: onOpen,
            child: AspectRatio(
              aspectRatio: .92,
              child: HexagramFigure(
                lines: lines,
                label: changing
                    ? null
                    : texts.phrases(Phrase.hexagram, {'n': hexagram.number}),
              ),
            ),
          ),
        ),
        const SizedBox(width: 22),
        Expanded(
          flex: 13,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExcludeSemantics(
                      child: MediaQuery.withNoTextScaling(
                        child: Text(
                          hexagram.chinese,
                          maxLines: 1,
                          softWrap: false,
                          style: ink.chinese(
                            (hexagram.chinese.length > 1 ? 66 : 88) * scale,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 8 * scale),
                    if (text != null)
                      WholeWords(text.name, ink.text(37 * scale, height: 1.1)),
                    Text(
                      '${hexagram.number}, ${hexagram.pinyin}',
                      style: ink.text(18, color: ink.soft),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.4,
      // The words stand below, so that the figure is at the same place here and
      // on the page that they open.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading,
          if (onOpen != null)
            TextAction(
              texts.phrases(Phrase.openHexagram),
              size: 16.5,
              onPressed: onOpen,
            ),
        ],
      ),
    );
  }
}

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
      final painter = TextPainter(
        text: TextSpan(text: name, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final longest = painter.minIntrinsicWidth;
      painter.dispose();
      final part = constraints.maxWidth / longest;
      return Text(
        name,
        style: part >= 1
            ? style
            : style.copyWith(fontSize: style.fontSize! * part * .98),
      );
    },
  );
}

/// Judgement, image and reading of a hexagram.
class HexagramBody extends StatelessWidget {
  /// The texts of [hexagram].
  const HexagramBody(this.hexagram, {super.key});

  /// Which one.
  final Hexagram hexagram;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final texts = Texts.of(context);
    final phrases = texts.phrases;
    final number = hexagram.number;
    final text = texts.hexagrams[number];
    final classic = texts.classic[number]!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (text == null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              phrases(Phrase.notWritten),
              style: ink.text(18, color: ink.soft),
            ),
          ),
        PassageText(
          title: phrases(Phrase.judgement),
          place: '$number.judgement',
          chinese: classic.judgement,
          rendering: text?.judgement,
        ),
        const SizedBox(height: 10),
        PassageText(
          title: phrases(Phrase.image),
          place: '$number.image',
          chinese: classic.image,
          rendering: text?.image,
        ),
        if (text != null) ...[
          const SizedBox(height: 10),
          Semantics(
            header: true,
            child: Text(
              phrases(Phrase.meaning),
              style: ink.text(18, color: ink.soft, strong: true),
            ),
          ),
          for (final part in text.reading) Paragraph(part.text),
        ],
      ],
    );
  }
}

/// One line of a hexagram, or the text of all six of hexagrams 1 and 2.
class LinePassage extends StatelessWidget {
  /// [line] of [hexagram], or its special statement when null.
  const LinePassage(this.hexagram, this.line, {super.key});

  /// Which hexagram.
  final Hexagram hexagram;

  /// 1 to 6, or null.
  final int? line;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final text = texts.hexagrams[hexagram.number];
    final classic = texts.classic[hexagram.number]!;
    final line = this.line;
    final written = line == null ? text?.allLines : text?.lines[line - 1];
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: PassageText(
        title: line == null
            ? texts.phrases(Phrase.allLines)
            : texts.phrases(Phrase.line, {'n': line}),
        place: '${hexagram.number}.${line ?? 'all'}',
        chinese: line == null ? classic.allLines! : classic.lines[line - 1],
        rendering: written?.rendering,
        essence: [?written?.essence.text],
      ),
    );
  }
}

/// The two trigrams of a hexagram: the upper one first, as they stand.
class TrigramPair extends StatelessWidget {
  /// The trigrams of [hexagram].
  const TrigramPair(this.hexagram, {super.key});

  /// Which hexagram.
  final Hexagram hexagram;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TrigramEntry(hexagram.upper, place: Phrase.upperTrigram),
      const SizedBox(height: 14),
      TrigramEntry(hexagram.lower, place: Phrase.lowerTrigram),
    ],
  );
}

/// A trigram: its figure, its names, what it stands for and what it means.
class TrigramEntry extends StatelessWidget {
  /// [trigram] as the lower or the upper one, or in both places if [place] is
  /// null.
  const TrigramEntry(this.trigram, {this.place, super.key});

  /// Which one.
  final Trigram trigram;

  /// [Phrase.lowerTrigram], [Phrase.upperTrigram] or null.
  final Phrase? place;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final texts = Texts.of(context);
    final text = texts.trigrams[trigram.name]!;
    final place = this.place;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            ExcludeSemantics(child: SmallHexagram(trigram.pattern, size: 40)),
            const SizedBox(width: 16),
            Expanded(
              // With large letters the Chinese goes below the name.
              child: Wrap(
                spacing: 14,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    place == null
                        ? text.name
                        : texts.phrases(place, {'name': text.name}),
                    style: ink.text(21, height: 1.25),
                  ),
                  Text(
                    '${trigram.chinese} ${trigram.pinyin}',
                    style: ink.text(18, color: ink.soft),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${text.image}; ${text.quality}',
          style: ink.text(18, color: ink.soft, italic: true),
        ),
        if (place != Phrase.upperTrigram) Paragraph(text.lower),
        if (place != Phrase.lowerTrigram) Paragraph(text.upper),
      ],
    );
  }
}

/// The questions that close a reading.
class ReflectionQuestions extends StatelessWidget {
  /// Shows [questions].
  const ReflectionQuestions(this.questions, {super.key});

  /// Three of them.
  final List<String> questions;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            Texts.of(context).phrases(Phrase.threeQuestions),
            style: ink.text(18, color: ink.green, strong: true),
          ),
        ),
        for (final question in questions)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Text(unbroken(question), style: ink.text(21, height: 1.3)),
          ),
      ],
    );
  }
}

/// A part of a page that opens when its title is pressed.
class FoldingSection extends StatefulWidget {
  /// Shows [title] and [summary], and [children] when open.
  const FoldingSection({
    required this.title,
    this.summary = '',
    required this.children,
    super.key,
  });

  /// Its title.
  final String title;

  /// A few words after it, which may be empty.
  final String summary;

  /// What it holds.
  final List<Widget> children;

  @override
  State<FoldingSection> createState() => _FoldingSectionState();
}

class _FoldingSectionState extends State<FoldingSection> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Press(
          expanded: _open,
          onPressed: () => setState(() => _open = !_open),
          child: Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 14,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [
                    Text(
                      widget.title,
                      style: ink.text(21, strong: _open, height: 1.3),
                    ),
                    if (widget.summary.isNotEmpty)
                      Text(
                        widget.summary,
                        style: ink.text(18, color: ink.soft, height: 1.42),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ExcludeSemantics(
                child: CustomPaint(
                  size: const Size.square(12),
                  painter: _Sign(ink.soft, _open),
                ),
              ),
            ],
          ),
        ),
        if (_open)
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: widget.children,
            ),
          ),
      ],
    );
  }
}

/// A plus that becomes a minus.
class _Sign extends CustomPainter {
  const _Sign(this.color, this.open);

  final Color color;
  final bool open;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      size.centerLeft(Offset.zero),
      size.centerRight(Offset.zero),
      paint,
    );
    if (!open) {
      canvas.drawLine(
        size.topCenter(Offset.zero),
        size.bottomCenter(Offset.zero),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Sign old) => old.open != open || old.color != color;
}
