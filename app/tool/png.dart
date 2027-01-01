import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

/// [image] as a PNG without transparency, which is what the stores take.
Future<Uint8List> opaquePng(ui.Image image) async {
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
