import 'package:flutter/widgets.dart';
import 'package:iching/paint/brush.dart';
import 'package:iching/theme.dart';

/// Paints the figure of the app: hexagram 61, Inner Sincerity, with its second
/// line in cinnabar. That line is the crane that calls from the shade and is
/// answered.
///
/// [first] is the corner, up and to the left, of the line at the bottom. Every
/// line is as large as [line], and [step] above the one before. With [only],
/// all of it has that colour.
void paintFigure(
  Canvas canvas,
  Offset first, {
  required Size line,
  required double step,
  Ink ink = Ink.day,
  Color? only,
}) {
  for (final (i, whole) in [true, true, false, false, true, true].indexed) {
    Rect part(double from, double to) => Rect.fromLTWH(
      first.dx + line.width * from,
      first.dy - i * step,
      line.width * (to - from),
      line.height,
    );
    final color = only ?? (i == 1 ? ink.red : ink.ink);
    if (whole) {
      paintStroke(canvas, part(0, 1), color, 3 + i * 5, dry: .5);
    } else {
      paintStroke(canvas, part(0, .43), color, 3 + i * 5, dry: .5);
      paintStroke(canvas, part(.57, 1), color, 4 + i * 5, dry: .5);
    }
  }
}
