import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';
import 'package:iching_core/iching_core.dart';

import '../language.dart';
import '../paint/baked.dart';
import '../paint/brush.dart';
import '../theme.dart';

/// The words for a line value: "old yin, changing".
Phrase phraseOf(LineValue value) => switch (value) {
  LineValue.oldYin => Phrase.oldYin,
  LineValue.youngYang => Phrase.youngYang,
  LineValue.youngYin => Phrase.youngYin,
  LineValue.oldYang => Phrase.oldYang,
};

/// The stable lines of a [hexagram], bottom first.
List<LineValue> stableLines(Hexagram hexagram) => [
  for (var line = 1; line <= 6; line++)
    hexagram.isYang(line) ? LineValue.youngYang : LineValue.youngYin,
];

/// Up to six brushed lines, growing from the bottom. Never mirrored.
class HexagramFigure extends StatelessWidget {
  /// The [lines], bottom first.
  const HexagramFigure({
    required this.lines,
    this.reveal,
    this.label,
    super.key,
  });

  /// The lines so far.
  final List<LineValue> lines;

  /// Brushes the last line, from 0 to 1.
  final Animation<double>? reveal;

  /// What a screen reader says for the whole figure. Without it, each line is
  /// read on its own.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final phrases = Texts.of(context).phrases;
    final figure = Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        children: [
          for (var n = 6; n >= 1; n--)
            Expanded(
              child: n > lines.length
                  ? const SizedBox.expand()
                  : Semantics(
                      label:
                          '${phrases(Phrase.line, {'n': n})}, '
                          '${phrases(phraseOf(lines[n - 1]))}',
                      // Heard as it is read, from the bottom up.
                      sortKey: OrdinalSortKey(n.toDouble()),
                      child: SizedBox.expand(
                        child: LineFigure(
                          lines[n - 1],
                          number: n,
                          reveal: n == lines.length ? reveal : null,
                        ),
                      ),
                    ),
            ),
        ],
      ),
    );
    return label == null
        ? figure
        : Semantics(label: label, excludeSemantics: true, child: figure);
  }
}

/// One brushed line, with its mark if it changes.
class LineFigure extends StatelessWidget {
  /// A line of [value], brushed as number [number].
  const LineFigure(this.value, {this.number = 1, this.reveal, super.key});

  /// What the coins gave.
  final LineValue value;

  /// Its place in the hexagram: each one is brushed a little differently.
  final int number;

  /// Brushes it, from 0 to 1.
  final Animation<double>? reveal;

  @override
  Widget build(BuildContext context) {
    final line = Baked(
      margin: 8,
      reveal: reveal,
      painter: _LinePainter(value, number, Ink.of(context)),
    );
    // Alone while it is brushed, as the coins are.
    return reveal == null ? line : RepaintBoundary(child: line);
  }
}

class _LinePainter extends CustomPainter {
  const _LinePainter(this.value, this.number, this.ink);

  final LineValue value;
  final int number;
  final Ink ink;

  @override
  void paint(Canvas canvas, Size size) {
    // The last part of the row is for the mark of a changing line.
    final width = size.width * .87;
    final height = size.height * .60;
    final top = (size.height - height) / 2;
    final color = value.isChanging ? ink.red : ink.ink;
    final seed = 21 + (number - 1) * 17;
    void stroke(double left, double width, int seed) => paintStroke(
      canvas,
      Rect.fromLTWH(left, top, width, height),
      color,
      seed,
      dry: .7,
    );

    if (value.isYang) {
      stroke(0, width, seed);
    } else {
      final part = width * .425;
      stroke(0, part, seed);
      stroke(width - part, part, seed + 5);
    }
    if (!value.isChanging) return;
    final r = (height * .30).clamp(4.0, 15.0);
    final centre = Offset(size.width - r - 1, size.height / 2);
    final mark = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = (height * .11).clamp(1.4, 4.0);
    if (value == LineValue.oldYang) {
      canvas.drawCircle(centre, r, mark);
    } else {
      canvas
        ..drawLine(centre + Offset(-r, -r), centre + Offset(r, r), mark)
        ..drawLine(centre + Offset(r, -r), centre + Offset(-r, r), mark);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.value != value || old.number != number || old.ink != ink;
}

/// A hexagram small enough for a list: plain lines, cheap to paint.
class SmallHexagram extends StatelessWidget {
  /// The figure of [pattern], 1 for yang and 0 for yin, bottom first.
  const SmallHexagram(this.pattern, {this.size = 34, super.key});

  /// The lines: six for a hexagram, three for a trigram.
  final String pattern;

  /// Its width.
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(size, size * (pattern.length == 3 ? .55 : 1)),
    painter: _SmallPainter(pattern, Ink.of(context).ink),
  );
}

class _SmallPainter extends CustomPainter {
  const _SmallPainter(this.pattern, this.ink);

  final String pattern;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final row = size.height / pattern.length;
    final thick = row * .52;
    final paint = Paint()..color = ink;
    for (var i = 0; i < pattern.length; i++) {
      final top = size.height - row * (i + .5) - thick / 2;
      if (pattern[i] == '1') {
        canvas.drawRect(Rect.fromLTWH(0, top, size.width, thick), paint);
      } else {
        final part = size.width * .42;
        canvas
          ..drawRect(Rect.fromLTWH(0, top, part, thick), paint)
          ..drawRect(Rect.fromLTWH(size.width - part, top, part, thick), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_SmallPainter old) =>
      old.pattern != pattern || old.ink != ink;
}
