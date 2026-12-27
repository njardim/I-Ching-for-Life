import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'grain.dart';

/// A sheet of xuan paper: a flat colour, faint clouds and loose fibres.
class PaperPainter extends CustomPainter {
  /// Paper of colour [paper] with fibres of colour [fibre].
  const PaperPainter(this.paper, this.fibre);

  /// The colour of the sheet.
  final Color paper;

  /// The colour of the fibres.
  final Color fibre;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = paper);
    final grain = Grain(3);
    Offset somewhere() =>
        Offset(grain.next() * size.width, grain.next() * size.height);
    final area = size.width * size.height / (390 * 844);

    for (var i = 0; i < 26 * area; i++) {
      canvas.drawCircle(
        somewhere(),
        60 + 90 * grain.next(),
        Paint()
          ..color = fibre.withValues(alpha: .022)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 46),
      );
    }
    for (var i = 0; i < 420 * area; i++) {
      final from = somewhere();
      final to =
          from +
          Offset.fromDirection(
            grain.next() * math.pi * 2,
            5 + 20 * grain.next(),
          );
      final bend =
          Offset.lerp(from, to, .5)! +
          Offset(grain.next() - .5, grain.next() - .5) * 9;
      canvas.drawPath(
        Path()
          ..moveTo(from.dx, from.dy)
          ..quadraticBezierTo(bend.dx, bend.dy, to.dx, to.dy),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .35 + .35 * grain.next()
          ..color = fibre.withValues(alpha: .04 + .09 * grain.next()),
      );
    }
  }

  @override
  bool shouldRepaint(PaperPainter old) =>
      old.paper != paper || old.fibre != fibre;
}
