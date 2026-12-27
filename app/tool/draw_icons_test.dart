// Draws the icon of the app for Android and iOS with the brush of the app:
//
//     cd app && flutter test tool/draw_icons_test.dart
//
// It is the trigram Fire, light and clarity, with its open line in cinnabar.
// It is written as a test only because that is how Flutter draws without a phone.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iching/paint/brush.dart';
import 'package:iching/paint/paper.dart';
import 'package:iching/theme.dart';

/// Draws the three lines around the middle of a square of [side], as wide as
/// [part] of it.
void _trigram(Canvas canvas, double side, double part, {Color? only}) {
  final width = side * part;
  final height = width * .185;
  final left = (side - width) / 2;
  Rect line(int index, double from, double to) => Rect.fromLTWH(
    left + width * from,
    side / 2 - height / 2 + (index - 1) * height * 1.75,
    width * (to - from),
    height,
  );
  final ink = only ?? Ink.day.ink;
  paintStroke(canvas, line(0, 0, 1), ink, 3, dry: .55);
  paintStroke(canvas, line(1, 0, .43), only ?? Ink.day.red, 8, dry: .4);
  paintStroke(canvas, line(1, .57, 1), only ?? Ink.day.red, 14, dry: .5);
  paintStroke(canvas, line(2, 0, 1), ink, 21, dry: .6);
}

/// Everything is drawn once at this side and made smaller from there.
const double _master = 1024;

Future<ui.Image> _draw(void Function(Canvas canvas) paint, int side) async {
  Future<ui.Image> image(void Function(Canvas) paint, int side) {
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder));
    return recorder.endRecording().toImage(side, side);
  }

  var drawn = await image(paint, _master.toInt());
  // By halves, so that no detail is skipped.
  while (drawn.width > side) {
    final next = drawn.width ~/ 2 > side ? drawn.width ~/ 2 : side;
    final from = drawn;
    drawn = await image(
      (canvas) => canvas.drawImageRect(
        from,
        Offset.zero & Size.square(from.width.toDouble()),
        Offset.zero & Size.square(next.toDouble()),
        Paint()..filterQuality = FilterQuality.medium,
      ),
      next,
    );
  }
  return drawn;
}

/// [image] as a PNG without transparency, which is what the App Store takes.
Future<Uint8List> _opaquePng(ui.Image image) async {
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  final pixels = data!.buffer.asUint8List();
  final rows = BytesBuilder();
  for (var y = 0; y < image.height; y++) {
    rows.addByte(0); // No filter.
    for (var x = 0; x < image.width; x++) {
      final at = (y * image.width + x) * 4;
      rows.add(Uint8List.sublistView(pixels, at, at + 3));
    }
  }
  final png = BytesBuilder()..add([137, 80, 78, 71, 13, 10, 26, 10]);
  Uint8List number(int value) =>
      (ByteData(4)..setUint32(0, value)).buffer.asUint8List();
  void chunk(String type, List<int> content) {
    final body = [...ascii.encode(type), ...content];
    png
      ..add(number(content.length))
      ..add(body)
      ..add(number(_crc(body)));
  }

  chunk('IHDR', [
    ...number(image.width),
    ...number(image.height),
    ...[8, 2, 0, 0, 0], // Eight bits of red, green and blue.
  ]);
  chunk('IDAT', ZLibCodec(level: 9).encode(rows.takeBytes()));
  chunk('IEND', const []);
  return png.takeBytes();
}

int _crc(List<int> bytes) {
  var crc = 0xFFFFFFFF;
  for (final byte in bytes) {
    crc ^= byte;
    for (var bit = 0; bit < 8; bit++) {
      crc = (crc >> 1) ^ (crc & 1 == 1 ? 0xEDB88320 : 0);
    }
  }
  return crc ^ 0xFFFFFFFF;
}

void main() {
  testWidgets('draws the icons', (tester) async {
    Future<void> save(
      String path,
      int side,
      void Function(Canvas canvas) paint, {
      bool opaque = false,
    }) async {
      final image = await _draw(paint, side);
      final bytes = opaque
          ? await _opaquePng(image)
          : (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer
                .asUint8List();
      File(path)
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(bytes);
    }

    void onPaper(Canvas canvas) {
      canvas.save();
      canvas.scale(2.6);
      PaperPainter(
        Ink.day.paper,
        Ink.day.fibre,
      ).paint(canvas, const Size.square(_master / 2.6));
      canvas.restore();
      _trigram(canvas, _master, .64);
    }

    await tester.runAsync(() async {
      const android = 'android/app/src/main/res/mipmap';
      const densities = {
        'mdpi': 1.0,
        'hdpi': 1.5,
        'xhdpi': 2.0,
        'xxhdpi': 3.0,
        'xxxhdpi': 4.0,
      };
      for (final MapEntry(key: name, value: scale) in densities.entries) {
        await save('$android-$name/ic_launcher.png', (48 * scale).round(), (
          canvas,
        ) {
          canvas.clipRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTWH(40, 40, _master - 80, _master - 80),
              const Radius.circular(210),
            ),
          );
          onPaper(canvas);
        });
        // Only the middle 66 of the 108 points are sure to be seen.
        final layer = (108 * scale).round();
        await save(
          '$android-$name/ic_launcher_foreground.png',
          layer,
          (canvas) => _trigram(canvas, _master, .46),
        );
        await save(
          '$android-$name/ic_launcher_monochrome.png',
          layer,
          (canvas) =>
              _trigram(canvas, _master, .46, only: const Color(0xFF000000)),
        );
      }

      const ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
      final contents = jsonDecode(
        File('$ios/Contents.json').readAsStringSync(),
      ) as Map<String, Object?>;
      final done = <String>{};
      for (final icon
          in (contents['images']! as List).cast<Map<String, Object?>>()) {
        final file = icon['filename']! as String;
        if (!done.add(file)) continue;
        final points = double.parse((icon['size']! as String).split('x').first);
        final scale = int.parse((icon['scale']! as String).replaceAll('x', ''));
        await save(
          '$ios/$file',
          (points * scale).round(),
          onPaper,
          opaque: true,
        );
      }
    });
  }, timeout: const Timeout(Duration(minutes: 5)));
}
