import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:iching_core/iching_core.dart';

import '../paint/baked.dart';
import '../paint/coin.dart';
import '../paint/grain.dart';
import '../theme.dart';

/// Where one coin lies: its place, as parts of the table, and its turn.
@immutable
final class CoinPose {
  /// A coin with [face] up.
  const CoinPose(this.face, this.x, this.y, this.angle);

  /// The side that is up.
  final CoinFace face;

  /// Its centre, from 0 to 1 of the table.
  final double x, y;

  /// How it is turned.
  final double angle;

  /// Three [faces] lying as if thrown. [look] only varies how they lie: it is
  /// given the faces and cannot change them.
  static List<CoinPose> scattered(List<CoinFace> faces, int look) {
    final grain = Grain(look);
    double about(double centre, double range) =>
        centre + (grain.next() - .5) * range;
    final order = look.isEven ? const [.34, .64, .30] : const [.62, .32, .66];
    return [
      for (final (i, face) in faces.indexed)
        CoinPose(
          face,
          about(.17 + .33 * i, .06),
          about(order[i], .10),
          grain.next() * math.pi * 2,
        ),
    ];
  }
}

/// Three coins on the paper, still or in the air.
class CoinTable extends StatefulWidget {
  /// Shows the coins flying from [from] to [to] as [flight] goes from 0 to 1.
  const CoinTable({
    required this.from,
    required this.to,
    required this.flight,
    super.key,
  });

  /// Where they were.
  final List<CoinPose> from;

  /// Where they land.
  final List<CoinPose> to;

  /// 0 before the throw, 1 when all is still.
  final Animation<double> flight;

  /// The part of the flight at which the first coin lands.
  static const double landing = .70;

  @override
  State<CoinTable> createState() => _CoinTableState();
}

class _CoinTableState extends State<CoinTable> {
  final Map<CoinFace, Oven> _faces = {
    for (final face in CoinFace.values) face: Oven(),
  };

  @override
  void dispose() {
    for (final oven in _faces.values) {
      oven.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.infinite,
    painter: _TablePainter(
      _faces,
      widget.from,
      widget.to,
      widget.flight,
      MediaQuery.devicePixelRatioOf(context),
      Ink.of(context),
    ),
  );
}

class _TablePainter extends CustomPainter {
  _TablePainter(
    this.faces,
    this.from,
    this.to,
    this.flight,
    this.pixelRatio,
    this.ink,
  ) : super(repaint: flight);

  final Map<CoinFace, Oven> faces;
  final List<CoinPose> from, to;
  final Animation<double> flight;
  final double pixelRatio;
  final Ink ink;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.min(size.width / 6.4, size.height / 2.9);
    final coins = [
      for (var i = 0; i < to.length; i++)
        CoinFlight(from[i], to[i], i, flight.value),
    ];
    Offset place(CoinFlight coin) =>
        Offset(coin.x * size.width, coin.y * size.height);
    for (final coin in coins) {
      if (coin.lift < 1) {
        paintCoinShadow(canvas, place(coin), r, coin.angle, coin.lift, ink);
      }
    }
    // The highest is the nearest to the eye.
    coins.sort((a, b) => a.lift.compareTo(b.lift));
    for (final coin in coins) {
      final at = place(coin) - Offset(0, coin.lift * size.height * 1.15);
      final scale = 1 + .16 * coin.lift;
      final turn = math.cos(coin.spin);
      final thickness = math.sin(coin.spin).abs() * r * .11;
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(coin.axis)
        ..scale(scale);
      if (thickness > .3) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(0, thickness / 2),
            width: r * 2,
            height: r * 2 * turn.abs() + thickness,
          ),
          Paint()..color = const Color(0xFF4A3719),
        );
      }
      canvas
        ..scale(1, math.max(turn.abs(), .02))
        ..rotate(coin.angle - coin.axis);
      final image = faces[coin.face]!.bake(
        CoinPainter(coin.face),
        Size.square(r * 2),
        pixelRatio,
      );
      canvas
        ..drawImageRect(
          image,
          Offset.zero & Size(image.width + 0.0, image.height + 0.0),
          Rect.fromCircle(
            center: Offset.zero,
            radius: image.width / pixelRatio / 2,
          ),
          Paint()..filterQuality = FilterQuality.medium,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_TablePainter old) =>
      old.from != from ||
      old.to != to ||
      old.flight != flight ||
      old.pixelRatio != pixelRatio ||
      old.ink != ink;
}

/// One coin at one moment of its flight.
final class CoinFlight {
  /// Coin number [index], on its way from [from] to [to].
  factory CoinFlight(CoinPose from, CoinPose to, int index, double time) {
    // Each coin leaves a little after the one before.
    final start = index * .05;
    final end = CoinTable.landing + index * .06;
    final t = ((time - start) / (end - start)).clamp(0.0, 1.0);
    final after = ((time - end) / (1 - end)).clamp(0.0, 1.0);
    // Half turns in the air: an odd number shows the other side.
    final halves =
        6 + index + (from.face == to.face ? index % 2 : 1 - index % 2);
    final spin = t * halves * math.pi;
    final upside = (spin / math.pi).round().isOdd;
    final faceUp = upside
        ? CoinFace.values.firstWhere((face) => face != from.face)
        : from.face;
    return CoinFlight._(
      face: faceUp,
      x: from.x + (to.x - from.x) * t,
      y: from.y + (to.y - from.y) * t,
      angle: from.angle + (to.angle - from.angle) * t,
      axis: .5 * index - .4,
      spin: spin,
      // Up and down, then one small bounce.
      lift: t < 1 ? 4 * t * (1 - t) : .10 * 4 * after * (1 - after),
    );
  }

  const CoinFlight._({
    required this.face,
    required this.x,
    required this.y,
    required this.angle,
    required this.axis,
    required this.spin,
    required this.lift,
  });

  /// The side that is up.
  final CoinFace face;

  /// Its centre, as parts of the table.
  final double x, y;

  /// How it is turned on the paper.
  final double angle;

  /// The line around which it spins.
  final double axis;

  /// How far it has spun.
  final double spin;

  /// How high it is, from 0 to 1.
  final double lift;
}
