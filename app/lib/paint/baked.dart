import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// Paints [painter] once into an image and shows the image from then on.
///
/// Ink, paper and bronze take many blurs each. Painting them again in every
/// frame would never reach 60 frames per second.
class Baked extends StatefulWidget {
  /// Bakes [painter], which may paint up to [margin] outside its box.
  const Baked({
    required this.painter,
    this.margin = 0,
    this.reveal,
    this.child,
    super.key,
  });

  /// What to paint. A new one that asks for repainting is baked again.
  final CustomPainter painter;

  /// Room around the box for soft edges.
  final double margin;

  /// When given, how much is seen from left to right, from 0 to 1, with a wet
  /// edge: this is how a line is brushed.
  final Animation<double>? reveal;

  /// Goes on top.
  final Widget? child;

  @override
  State<Baked> createState() => _BakedState();
}

class _BakedState extends State<Baked> {
  final Oven _oven = Oven();

  @override
  void dispose() {
    _oven.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _BakedPainter(
      _oven,
      widget.painter,
      widget.margin,
      MediaQuery.devicePixelRatioOf(context),
      widget.reveal,
    ),
    child: widget.child,
  );
}

/// Keeps one baked image and the conditions it was made for.
class Oven {
  ui.Image? _image;
  CustomPainter? _painter;
  Size? _size;
  double? _pixelRatio;

  /// The image of [painter] at [size], made now if needed.
  ui.Image bake(
    CustomPainter painter,
    Size size,
    double pixelRatio, {
    double margin = 0,
  }) {
    final image = _image;
    if (image != null &&
        _size == size &&
        _pixelRatio == pixelRatio &&
        (identical(_painter, painter) || !painter.shouldRepaint(_painter!))) {
      return image;
    }
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..scale(pixelRatio)
      ..translate(margin, margin);
    painter.paint(canvas, size);
    final picture = recorder.endRecording();
    image?.dispose();
    _painter = painter;
    _size = size;
    _pixelRatio = pixelRatio;
    final baked = _image = picture.toImageSync(
      ((size.width + margin * 2) * pixelRatio).ceil(),
      ((size.height + margin * 2) * pixelRatio).ceil(),
    );
    picture.dispose();
    return baked;
  }

  /// Lets the image go.
  void dispose() {
    _image?.dispose();
    _image = null;
  }
}

class _BakedPainter extends CustomPainter {
  _BakedPainter(
    this.oven,
    this.painter,
    this.margin,
    this.pixelRatio,
    this.reveal,
  ) : super(repaint: reveal);

  final Oven oven;
  final CustomPainter painter;
  final double margin, pixelRatio;
  final Animation<double>? reveal;

  @override
  void paint(Canvas canvas, Size size) {
    final seen = reveal?.value ?? 1;
    if (seen <= 0 || size.isEmpty) return;
    final image = oven.bake(painter, size, pixelRatio, margin: margin);
    final from = Offset.zero & Size(image.width + 0.0, image.height + 0.0);
    final to = Rect.fromLTWH(
      -margin,
      -margin,
      from.width / pixelRatio,
      from.height / pixelRatio,
    );
    final paint = Paint()..filterQuality = FilterQuality.medium;
    if (seen >= 1) {
      canvas.drawImageRect(image, from, to, paint);
      return;
    }
    const wet = 22.0;
    final edge = to.left + (to.width + wet) * seen;
    canvas
      ..saveLayer(to, Paint())
      ..clipRect(Rect.fromLTRB(to.left, to.top, edge, to.bottom))
      ..drawImageRect(image, from, to, paint)
      ..drawRect(
        Rect.fromLTRB(edge - wet, to.top, edge, to.bottom),
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = ui.Gradient.linear(
            Offset(edge - wet, 0),
            Offset(edge, 0),
            const [Color(0xFF000000), Color(0x00000000)],
          ),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_BakedPainter old) =>
      old.pixelRatio != pixelRatio ||
      old.margin != margin ||
      old.reveal != reveal ||
      painter.shouldRepaint(old.painter);
}
