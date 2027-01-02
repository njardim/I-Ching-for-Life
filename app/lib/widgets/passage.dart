import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';
import 'package:iching_core/iching_core.dart';

import '../app.dart';
import '../language.dart';
import '../theme.dart';
import 'controls.dart';
import 'hexagram.dart';
import 'rendering_text.dart';
import 'sheet.dart';

/// "11, Free Flow", or the pinyin while the hexagram has no text. The name is
/// the one in the texts that the user reads, with the marks of an edition.
String nameOf(Hexagram hexagram, Library texts) =>
    '${hexagram.number}, '
    '${texts.nameOf(hexagram.number) ?? hexagram.pinyin}';

/// How the Chinese name of [hexagram] is spelt by who the user reads. Null where
/// the name is already that, as in Legge, who does not translate it.
String? spellingOf(Hexagram hexagram, Library texts) => texts.edition == null
    ? hexagram.pinyin
    : texts.edited[hexagram.number]?.spelling;

/// The number and the name of a hexagram, on lines that break no word.
class HexagramName extends StatelessWidget {
  /// The name of [hexagram] in [style].
  const HexagramName(this.hexagram, this.style, {super.key});

  /// Which one.
  final Hexagram hexagram;

  /// How to write it.
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    return WholeWords(
      nameOf(hexagram, texts),
      style,
      locale: localeOfEdition(texts),
    );
  }
}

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

  /// What it is, or null where a title above already says it.
  final String? title;

  /// Its place, by which a note on the sources is found.
  final String place;

  /// The original.
  final String chinese;

  /// What the original says, or null while it is not written: then the
  /// Chinese shows at once.
  final String? rendering;

  /// The interpretation.
  final List<String> essence;

  /// Whether it is the text that prevails, where the answer is given.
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
        if (widget.title case final title?) ...[
          PartTitle(title, color: widget.large ? ink.ink : null),
          const SizedBox(height: 4),
        ],
        if (widget.rendering case final rendering?)
          RenderingText(
            rendering,
            size: widget.large ? 28 : 22,
            height: widget.large ? 1.22 : 1.28,
          )
        else if (widget.large)
          Text(
            phrases(Phrase.notWritten),
            style: ink.text(18, color: ink.soft),
          ),
        if (_open || !written)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text.rich(
              spokenChinese(widget.chinese),
              style: ink.chinese(23),
            ),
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
    child: Text.rich(
      TextSpan(
        children: [
          for (final (index, part) in unbroken(text).split('*').indexed)
            TextSpan(
              text: part,
              style: index.isOdd
                  ? Ink.of(context).text(
                      18.5,
                      height: 1.45,
                      color: Ink.of(context).green,
                      strong: true,
                    )
                  : null,
            ),
        ],
      ),
      style: Ink.of(context).text(18.5, height: 1.45),
    ),
  );
}

/// What divides a reading from what can be done with it.
class RuleBeforeActions extends StatelessWidget {
  /// A rule with an empty line of text on each side.
  const RuleBeforeActions({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    // The first action has room of its own above its words.
    padding: EdgeInsets.only(top: 18, bottom: 16),
    child: Rule(),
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
    final name = texts.nameOf(hexagram.number);
    final spelling = spellingOf(hexagram, texts);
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
          child: Semantics(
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
                if (name != null)
                  WholeWords(
                    // Where the name is the Chinese one there is nothing to put
                    // below, and the number goes with it.
                    spelling == null ? nameOf(hexagram, texts) : name,
                    ink.text(37 * scale, height: 1.1),
                    locale: localeOfEdition(texts),
                  ),
                if (spelling != null)
                  Text(
                    '${hexagram.number}, $spelling',
                    style: ink.text(18, color: ink.soft),
                  ),
              ],
            ),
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

/// Judgement, image and interpretation of a hexagram.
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
    final rendering = texts.renderingOf(number);
    final text = texts.interpretationOf(number);
    final classic = texts.classic[number]!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (rendering == null)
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
          rendering: rendering?.judgement,
        ),
        const SizedBox(height: 10),
        PassageText(
          title: phrases(Phrase.image),
          place: '$number.image',
          chinese: classic.image,
          rendering: rendering?.image,
        ),
        if (text != null) ...[
          const SizedBox(height: 10),
          PartTitle(phrases(Phrase.meaning)),
          for (final part in text.reading) Paragraph(part.text),
        ],
      ],
    );
  }
}

/// One line of a hexagram, or the text of all six of hexagrams 1 and 2. What
/// opens it has its title.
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
    final rendering = texts.renderingOf(hexagram.number);
    final text = texts.interpretationOf(hexagram.number);
    final classic = texts.classic[hexagram.number]!;
    final line = this.line;
    return PassageText(
      title: null,
      place: '${hexagram.number}.${line ?? 'all'}',
      chinese: line == null ? classic.allLines! : classic.lines[line - 1],
      rendering: line == null
          ? rendering?.allLines
          : rendering?.lines[line - 1],
      essence: [
        ?(line == null ? text?.allLines : text?.lines[line - 1])?.essence.text,
      ],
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
///
/// In a hexagram it is in the words of the edition that the user reads, and then
/// without our interpretation. Learn teaches it in ours.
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
    final edited = place == null ? null : texts.editedTrigrams[trigram.name];
    final locale = edited == null ? null : localeOfEdition(texts);
    final name = edited?.name ?? text.name;
    final image = edited?.image ?? text.image;
    final quality = edited?.quality ?? text.quality;
    final spelling = edited == null ? trigram.pinyin : edited.spelling;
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
                  Text.rich(
                    markedSpan(
                      place == null
                          ? name
                          : texts.phrases(place, {'name': name}),
                      ink.text(21, height: 1.25),
                    ),
                  ),
                  Text.rich(
                    TextSpan(
                      children: [
                        spokenChinese(trigram.chinese),
                        if (spelling != null) TextSpan(text: ' $spelling'),
                      ],
                    ),
                    style: ink.text(18, color: ink.soft),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text.rich(
          TextSpan(
            // Who ends the first with a full stop has two sentences.
            text: '$image${image.endsWith('.') ? '' : ';'} $quality',
            locale: locale,
          ),
          style: ink.text(18, color: ink.soft, italic: true),
        ),
        if (edited == null) ...[
          if (place != Phrase.upperTrigram) Paragraph(text.lower),
          if (place != Phrase.lowerTrigram) Paragraph(text.upper),
        ],
      ],
    );
  }
}

/// The questions that close a reading and the page of a hexagram, after a rule
/// like the one above the sections.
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
        const SizedBox(height: 10),
        const Rule(),
        const SizedBox(height: 28),
        PartTitle(
          Texts.of(context).phrases(Phrase.threeQuestions),
          color: ink.green,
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
    this.small = false,
    this.open = false,
    this.color,
    required this.children,
    super.key,
  });

  /// Its title.
  final String title;

  /// Whether it is open from the start.
  final bool open;

  /// The colour of the title of a [small] one that matters: soft, unless given.
  final Color? color;

  /// Whether it is a part inside another, titled as the texts in it are.
  final bool small;

  /// A few words after it, which may be empty, or a name with the marks of an
  /// edition.
  final String summary;

  /// What it holds.
  final List<Widget> children;

  @override
  State<FoldingSection> createState() => _FoldingSectionState();
}

class _FoldingSectionState extends State<FoldingSection> {
  late bool _open = widget.open;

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
                // Only where the summary goes below is the row taller for it.
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Wrap(
                    spacing: 14,
                    crossAxisAlignment: WrapCrossAlignment.end,
                    children: [
                      Text(
                        widget.title,
                        style: widget.small
                            ? ink.text(
                                18,
                                color: widget.color ?? ink.soft,
                                strong: widget.color != null,
                              )
                            : ink.text(21, strong: _open, height: 1.3),
                      ),
                      if (widget.summary.isNotEmpty)
                        WholeWords(
                          widget.summary,
                          ink.text(18, color: ink.soft, height: 1.42),
                        ),
                    ],
                  ),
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
            padding: EdgeInsets.only(
              top: widget.small ? 0 : 6,
              bottom: widget.small ? 2 : 22,
            ),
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
