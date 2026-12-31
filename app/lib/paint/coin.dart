import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:iching_core/iching_core.dart';

import '../theme.dart';
import 'baked.dart';
import 'grain.dart';

/// How large the square hole is, as a part of the radius.
const double coinHole = .235;

/// One side of a bronze cash coin of the Qianlong reign, seen from above and
/// without shadow.
///
/// The inscribed side, 乾隆通寶, is yin. The other has the mint of Beijing in
/// Manchu, `boo ciowan`, and is yang. They also differ in colour, so that the
/// two can be told apart without reading.
class CoinPainter extends CustomPainter {
  /// The side [face].
  const CoinPainter(this.face);

  /// The side that is seen.
  final CoinFace face;

  static const Offset _light = Offset(-.67, -.74);
  static const Color _dark = Color(0xFF1C1207);

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final yin = face == CoinFace.yin;
    final high = yin ? const Color(0xFF9C7E4B) : const Color(0xFFD9B871);
    final middle = yin ? const Color(0xFF6E5430) : const Color(0xFFB08B47);
    final low = yin ? const Color(0xFF3F2F1B) : const Color(0xFF76592B);
    final grain = Grain(yin ? 4 : 9);
    Rect square(double half) =>
        Rect.fromCircle(center: Offset.zero, radius: half);
    MaskFilter soft(double part) => MaskFilter.blur(BlurStyle.normal, r * part);

    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..save()
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addOval(square(r))
          ..addRect(square(r * coinHole)),
      )
      ..drawPaint(
        Paint()
          ..shader = ui.Gradient.radial(
            _light * r * .55,
            r * 1.7,
            [high, middle, low],
            [0, .52, 1],
          ),
      )
      // The field, lower than the rims.
      ..drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addOval(square(r * .845))
          ..addRect(square(r * (coinHole + .085))),
        Paint()..color = low.withValues(alpha: yin ? .52 : .30),
      );
    // Patina.
    for (var i = 0; i < 130; i++) {
      final green = grain.next() < .30;
      canvas.drawCircle(
        Offset.fromDirection(
          grain.next() * 2 * math.pi,
          math.sqrt(grain.next()) * r,
        ),
        r * (.01 + .07 * math.pow(grain.next(), 3)),
        Paint()
          ..color = green
              ? const Color(0xFF5E7F68).withValues(alpha: .22)
              : _dark.withValues(alpha: .16)
          ..maskFilter = soft(.012),
      );
    }
    void rim(Path path, double width) {
      for (final (towards, color, alpha) in [
        (1, high, .85),
        (-1, _dark, .62),
      ]) {
        canvas.drawPath(
          path.shift(_light * r * .014 * towards.toDouble()),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * width
            ..color = color.withValues(alpha: alpha)
            ..maskFilter = soft(.009),
        );
      }
    }

    rim(Path()..addOval(square(r * .845)), .018);
    rim(Path()..addRect(square(r * (coinHole + .085))), .016);
    canvas.restore();

    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * .015
      ..color = _dark.withValues(alpha: .78);
    canvas
      ..drawCircle(Offset.zero, r * .992, edge)
      ..drawRect(square(r * coinHole), edge);

    // Characters in relief: shade, light and face.
    void relief(
      String text,
      String font,
      double part,
      Offset at, [
      double turn = 0,
    ]) {
      for (final (shift, color) in [
        (-.018, _dark.withValues(alpha: .85)),
        (.014, high.withValues(alpha: .95)),
        (.0, Color.lerp(high, middle, yin ? .25 : .45)!),
      ]) {
        final painter = TextPainter(
          text: TextSpan(
            text: text,
            style: TextStyle(
              fontFamily: font,
              fontSize: r * part,
              height: 1,
              color: color,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final place = at * r + _light * r * shift;
        canvas
          ..save()
          ..translate(place.dx, place.dy)
          ..rotate(turn);
        painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
        canvas.restore();
        painter.dispose();
      }
    }

    if (yin) {
      // Read top, bottom, right, left.
      const d = .575;
      relief('乾', Fonts.song, .46, const Offset(0, -d));
      relief('隆', Fonts.song, .46, const Offset(0, d));
      relief('通', Fonts.song, .46, const Offset(d, 0));
      relief('寶', Fonts.song, .46, const Offset(-d, 0));
    } else {
      relief('ᠪᠣᠣ', Fonts.manchu, .40, const Offset(-.565, 0), math.pi / 2);
      relief('ᠴᡳᠣᠸᠠᠨ', Fonts.manchu, .34, const Offset(.565, 0), math.pi / 2);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(CoinPainter old) => old.face != face;
}

/// The two sides of the coin, each painted once for all the coins that show it.
class CoinPictures {
  final Map<CoinFace, Oven> _sides = {
    for (final face in CoinFace.values) face: Oven(),
  };

  /// Draws [face] at [centre], with radius [r].
  void draw(
    Canvas canvas,
    CoinFace face,
    Offset centre,
    double r,
    double pixelRatio,
  ) {
    final image = _sides[face]!.bake(
      CoinPainter(face),
      Size.square(r * 2),
      pixelRatio,
    );
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width + 0.0, image.height + 0.0),
      Rect.fromCircle(center: centre, radius: image.width / pixelRatio / 2),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  /// Lets the pictures go.
  void dispose() {
    for (final oven in _sides.values) {
      oven.dispose();
    }
  }
}

/// The shadow on [ink]'s paper of a coin of radius [r] lying at [at], or [lift]
/// above it.
void paintCoinShadow(
  Canvas canvas,
  Offset at,
  double r,
  double angle,
  double lift,
  Ink ink,
) {
  final centre = at + Offset(r * (.05 + .30 * lift), r * (.09 + .55 * lift));
  final hole = Path()
    ..addRect(Rect.fromCircle(center: Offset.zero, radius: r * coinHole * .9));
  canvas.drawPath(
    Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(Rect.fromCircle(center: centre, radius: r * .99))
      ..addPath(hole.transform(Matrix4.rotationZ(angle).storage), centre),
    Paint()
      ..color = Color.lerp(ink.shadow, ink.farShadow, lift)!
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * (.06 + .20 * lift)),
  );
}

/// The shadow of a coin at rest that fills the box.
class CoinShadowPainter extends CustomPainter {
  /// A shadow on [ink]'s paper.
  const CoinShadowPainter(this.ink);

  /// The colours of the sheet.
  final Ink ink;

  @override
  void paint(Canvas canvas, Size size) => paintCoinShadow(
    canvas,
    size.center(Offset.zero),
    size.width / 2,
    0,
    0,
    ink,
  );

  @override
  bool shouldRepaint(CoinShadowPainter old) => old.ink != ink;
}

/// The outline of a coin that has no side yet.
class EmptyCoinPainter extends CustomPainter {
  /// An outline of colour [ink].
  const EmptyCoinPainter(this.ink);

  /// Its colour.
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero), r = size.width / 2;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = ink;
    canvas
      ..drawCircle(centre, r - 1, paint)
      ..drawRect(Rect.fromCircle(center: centre, radius: r * coinHole), paint);
  }

  @override
  bool shouldRepaint(EmptyCoinPainter old) => old.ink != ink;
}
