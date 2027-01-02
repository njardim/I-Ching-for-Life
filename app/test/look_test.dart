import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iching/device.dart';
import 'package:iching/theme.dart';
import 'package:iching_core/iching_core.dart';

import 'support.dart';

/// The contrast of two colours as WCAG defines it, from 1 to 21.
double contrast(Color a, Color b) {
  final [light, dark] = [a.computeLuminance(), b.computeLuminance()]
    ..sort((x, y) => y.compareTo(x));
  return (light + .05) / (dark + .05);
}

/// The characters that the font in [path] can draw, from its `cmap` table.
Set<int> characters(String path) {
  final data = ByteData.sublistView(File(path).readAsBytesSync());
  final tables = data.getUint16(4);
  for (var i = 0; i < tables; i++) {
    final record = 12 + i * 16;
    if (data.getUint32(record) != 0x636D6170) continue; // "cmap"
    final cmap = data.getUint32(record + 8);
    final found = <int>{};
    for (var j = 0; j < data.getUint16(cmap + 2); j++) {
      final table = cmap + data.getUint32(cmap + 4 + j * 8 + 4);
      switch (data.getUint16(table)) {
        case 4:
          final segments = data.getUint16(table + 6) ~/ 2;
          for (var s = 0; s < segments; s++) {
            final end = data.getUint16(table + 14 + s * 2);
            final start = data.getUint16(table + 16 + (segments + s) * 2);
            for (var c = start; c <= end && c != 0xFFFF; c++) {
              found.add(c);
            }
          }
        case 12:
          for (var g = 0; g < data.getUint32(table + 12); g++) {
            final group = table + 16 + g * 12;
            for (
              var c = data.getUint32(group);
              c <= data.getUint32(group + 4);
              c++
            ) {
              found.add(c);
            }
          }
      }
    }
    return found;
  }
  throw StateError('$path has no cmap');
}

void main() {
  setUpAll(loadFonts);

  test('text reads well on both papers (WCAG AA)', () {
    for (final ink in const [Ink.day, Ink.night]) {
      for (final color in [ink.ink, ink.soft, ink.red, ink.green]) {
        expect(contrast(color, ink.paper), greaterThanOrEqualTo(4.5));
      }
    }
  });

  test('a coin in the air has a shadow that is seen on both papers', () {
    for (final ink in const [Ink.day, Ink.night]) {
      for (final shadow in [ink.shadow, ink.farShadow]) {
        final seen = Color.alphaBlend(shadow, ink.paper);
        expect(contrast(seen, ink.paper), greaterThan(1.05));
      }
    }
  });

  test('the fonts have every character that is shown', () {
    final latin = [
      for (final style in const ['Regular', 'Italic', 'SemiBold'])
        characters('fonts/EBGaramond-$style.ttf'),
    ];
    final chinese = {
      ...characters('fonts/LXGWWenKaiTC-Regular.ttf'),
      ...characters('fonts/NotoSerifTC-Medium.ttf'),
    };
    final shown = [
      for (final file in Directory(
        '../content',
      ).listSync(recursive: true).whereType<File>())
        if (file.path.endsWith('.json') && !file.path.contains('lexicon'))
          file.readAsStringSync(),
      for (final hexagram in Hexagram.all)
        '${hexagram.chinese}${hexagram.pinyin}',
    ].join().runes.toSet().where((c) => c > 0x20);
    expect(shown.length, greaterThan(500));
    bool isChinese(int c) => c >= 0x2E80 && c < 0x10000 || c >= 0x20000;
    for (final c in shown) {
      final name = 'U+${c.toRadixString(16)} ${String.fromCharCode(c)}';
      if (isChinese(c)) {
        expect(chinese, contains(c), reason: name);
      } else {
        for (final font in latin) {
          expect(font, contains(c), reason: name);
        }
      }
    }
  });

  group('pictures', () {
    setUp(() {
      final before = goldenFileComparator as LocalFileComparator;
      goldenFileComparator = _NearlyEqual(before.basedir);
      addTearDown(() => goldenFileComparator = before);
    });

    Future<void> expectPicture(String name) => expectLater(
      find.byType(RepaintBoundary).first,
      matchesGoldenFile('pictures/$name.png'),
    );

    for (final paper in const ['day', 'night']) {
      testWidgets(paper, (tester) async {
        final device = await openApp(
          tester,
          device: FakeDevice({'welcomed': true, 'paper': paper}),
          coins: const [
            LineValue.youngYang,
            LineValue.youngYang,
            LineValue.oldYin,
            LineValue.youngYin,
            LineValue.youngYang,
            LineValue.youngYin,
          ],
        );
        await expectPicture('ask-$paper');
        await press(tester, find.text('Começar'));
        await throwAll(tester);
        await press(tester, find.text('Ler'));
        await expectPicture('reading-$paper');
        await press(tester, find.text('Ver este hexagrama'));
        await expectPicture('hexagram-$paper');
        await goBack(tester);
        await press(tester, find.text('Partilhar'));
        await expectPicture('share-$paper');
        await goBack(tester);
        await press(tester, find.text('Guardar'));
        await press(tester, find.text('Decisões'));
        await expectPicture('save-$paper');
        await press(tester, find.text('Guardar'));
        await goBack(tester);
        await press(tester, find.text('Índice'));
        await press(tester, find.text('Diário'));
        await expectPicture('journal-$paper');
        await press(tester, find.text('Cópia de segurança'));
        await expectPicture('backup-$paper');
        await press(tester, find.text('Fazer uma cópia'));
        await expectPicture('passphrase-$paper');
        await goBack(tester);
        await goBack(tester);
        await goBack(tester);
        await press(tester, find.text('Definições'));
        await press(tester, find.text('Bloquear a aplicação'));
        await expectPicture('settings-$paper');
        device.owner = () => Owner.notHere;
        await leaveApp(tester);
        await returnToApp(tester);
        await expectPicture('locked-$paper');
      });

      testWidgets('$paper, the lines that change', (tester) async {
        await openApp(
          tester,
          device: FakeDevice({'welcomed': true, 'paper': paper}),
          size: const Size(390, 2600),
          coins: const [
            LineValue.youngYang,
            LineValue.youngYin,
            LineValue.oldYang,
            LineValue.youngYin,
            LineValue.oldYang,
            LineValue.youngYin,
          ],
        );
        await press(tester, find.text('Começar'));
        await throwAll(tester);
        await press(tester, find.text('Ler'));
        await press(tester, find.text('Linhas do hexagrama'));
        await expectPicture('changing-$paper');
      });

      testWidgets('$paper, in the words of Legge', (tester) async {
        await openApp(
          tester,
          device: FakeDevice({
            'welcomed': true,
            'paper': paper,
            'edition': 'legge',
          }),
        );
        await press(tester, find.text('Índice'));
        await press(tester, find.text('Os 64 hexagramas'));
        await press(tester, find.textContaining(RegExp('^3, ')));
        await expectPicture('edition-$paper');
      });

      testWidgets('$paper, in the words of Wilhelm', (tester) async {
        await openApp(
          tester,
          device: FakeDevice({
            'welcomed': true,
            'paper': paper,
            'edition': 'wilhelm',
          }),
        );
        await press(tester, find.text('Índice'));
        await press(tester, find.text('Os 64 hexagramas'));
        await press(tester, find.textContaining(RegExp('^3, ')));
        await expectPicture('wilhelm-$paper');
      });
    }
  });
}

/// Accepts a picture when few pixels differ: soft edges are not drawn exactly
/// the same by every processor.
class _NearlyEqual extends LocalFileComparator {
  _NearlyEqual(Uri folder) : super(folder.resolve('look_test.dart'));

  static const double _allowed = .005;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    if (result.passed || result.diffPercent <= _allowed) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}
