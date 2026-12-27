import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'grain.dart';

/// Paints one brush stroke, from left to right, filling [area].
///
/// [dry] is how much paper shows through towards the end, and [wild] how far the
/// stroke strays from a ruled line, both from 0 to 1.
void paintStroke(
  Canvas canvas,
  Rect area,
  Color ink,
  int seed, {
  double dry = .6,
  double wild = 1,
}) {
  final grain = Grain(seed);
  final w = area.width, h = area.height;
  double some(double least, double most) =>
      least + (most - least) * grain.next();

  final tilt = (grain.next() - .66) * h * .34 * wild;
  final capLeft = h * some(.42, .56), capRight = h * some(.50, .80);
  final head = some(.10, .17) * (.4 + .6 * wild);
  final tail = some(.05, .15) * (.4 + .6 * wild);
  final waistAt = some(.42, .64);
  final waist = some(.10, .20) * (.15 + .85 * wild);
  final slantLeft = h * some(.10, .26), slantRight = h * some(.05, .21);

  double bump(double x) => math.exp(-x * x);
  double cap(double distance, double radius) => distance >= radius
      ? 1
      : math
            .pow(
              1 - math.pow(1 - (distance / radius).clamp(0.0, 1.0), 2.3),
              1 / 2.3,
            )
            .toDouble();

  const steps = 140;
  final top = <Offset>[], bottom = <Offset>[];
  for (var i = 0; i <= steps; i++) {
    // More points near both ends, where the outline turns.
    final u = i / steps;
    final t = u - math.sin(2 * math.pi * u) / (2 * math.pi) * .55;
    final d = w * t;
    final pressure =
        (.93 -
            waist * bump((t - waistAt) / .30) +
            head * bump((d - h * .55) / (h * .55)) +
            tail * bump((w - d - h * .60) / (h * .6))) *
        cap(d, capLeft) *
        cap(w - d, capRight);
    final middle =
        area.center.dy +
        tilt * (t - .5) +
        math.sin(t * math.pi * 1.1 + seed) * h * .035 * wild * wild;
    final half = h * .5 * pressure;
    final edge = (.35 + .65 * t) * wild;
    final nearLeft = (1 - d / (h * .9)).clamp(0.0, 1.0);
    final nearRight = (1 - (w - d) / (h * .9)).clamp(0.0, 1.0);
    double ragged(int seed, double x, double size) =>
        (Grain.rough(seed, x) - .5) * h * size * edge;
    double fine(int seed, double x, double size) =>
        (Grain.along(seed, x) - .5) * h * size * edge;
    top.add(
      Offset(
        area.left +
            d +
            (slantLeft * nearLeft - slantRight * nearRight * .2) * pressure,
        middle -
            half +
            ragged(seed, d / h * 1.5, .13) +
            fine(seed + 3, d / h * 11, .030),
      ),
    );
    bottom.add(
      Offset(
        area.left +
            d +
            (slantRight * nearRight * .4 - slantLeft * nearLeft * .25) *
                pressure,
        middle +
            half +
            ragged(seed + 40, d / h * 1.3, .17) +
            fine(seed + 5, d / h * 13, .036),
      ),
    );
  }
  final outline = Path()..addPolygon([...top, ...bottom.reversed], true);

  canvas.saveLayer(area.inflate(h * 1.2), Paint());
  // Ink that crept into the fibres.
  canvas.drawPath(
    outline,
    Paint()
      ..color = ink.withValues(alpha: .20)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, h * .09),
  );
  canvas.drawPath(
    outline,
    Paint()
      ..shader = ui.Gradient.linear(
        area.centerLeft,
        area.centerRight,
        [
          for (final a in [.97, .90, .80, .90]) ink.withValues(alpha: a),
        ],
        [0, .35, .82, 1],
      )
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, h * .012),
  );
  canvas
    ..save()
    ..clipPath(outline);
  // Where the ink pooled.
  for (var i = 0; i < 26; i++) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(
          some(area.left, area.right),
          some(area.top, area.bottom),
        ),
        width: h * some(1, 4),
        height: h * .25,
      ),
      Paint()
        ..color = ink.withValues(alpha: .20)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, h * .10),
    );
  }
  // "Flying white": the paper between the bristles of a brush running dry.
  final streaks = (70 * dry * (w / 260)).round() + 8;
  for (var i = 0; i < streaks; i++) {
    final y = area.top + h * some(.06, .94);
    final from = math.pow(grain.next(), .50 + .4 * (1 - dry)) * .90 + .07;
    final length = some(.05, .47) * (.4 + dry);
    final paint = Paint()
      ..blendMode = BlendMode.dstOut
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = h * (.012 + .040 * math.pow(grain.next(), 2.2))
      ..color = Color.from(
        alpha: .35 + .6 * grain.next() * dry,
        red: 0,
        green: 0,
        blue: 0,
      );
    final streak = Path();
    var down = false;
    for (var k = 0; k <= 46; k++) {
      final t = from + length * k / 46;
      if (t > 1.02) break;
      final point = Offset(
        area.left + w * t,
        y + tilt * (t - .5) + (Grain.along(i, t * 9) - .5) * h * .05,
      );
      final touches = Grain.along(seed * 31 + i, t * 38) > .36;
      if (touches && down) {
        streak.lineTo(point.dx, point.dy);
      } else if (touches) {
        streak.moveTo(point.dx, point.dy);
      }
      down = touches;
    }
    canvas.drawPath(streak, paint);
  }
  canvas
    ..restore()
    ..restore();
}

/// A single thin stroke, for underlining and separating.
class StrokePainter extends CustomPainter {
  /// A stroke of [ink], number [seed].
  const StrokePainter(this.ink, this.seed);

  /// Its colour.
  final Color ink;

  /// Which stroke.
  final int seed;

  @override
  void paint(Canvas canvas, Size size) => paintStroke(
    canvas,
    Rect.fromLTWH(0, size.height * .3, size.width, size.height * .42),
    ink,
    seed,
    dry: .92,
  );

  @override
  bool shouldRepaint(StrokePainter old) => old.ink != ink || old.seed != seed;
}
