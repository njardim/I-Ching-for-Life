import 'dart:io';

import 'package:iching_core/iching_core.dart';
import 'package:test/test.dart';

void main() {
  // The specification is the source of the table, and tools/source_compare
  // checks that one against the Chinese texts.
  final spec = File('../../docs/SPEC.md').readAsStringSync();

  test('the 64 hexagrams are those of the specification', () {
    final block = spec.split('### 3.4')[1].split('```')[1];
    final table = RegExp(r'(\d+):([^:|\n]+):([^:|\n]+):([01]{6})')
        .allMatches(block)
        .map((m) => m.groups([1, 2, 3, 4]))
        .toList();

    expect(table, hasLength(64));
    expect([
      for (final h in Hexagram.all)
        ['${h.number}', h.chinese, h.pinyin, h.pattern],
    ], table);
  });

  test('the 8 trigrams are those of the specification', () {
    final line = RegExp('Trigrams, bottom to top: (.*)')
        .firstMatch(spec)!
        .group(1)!;
    final table = RegExp(r'(\S) (\S+) (\w+) `([01]{3})`')
        .allMatches(line)
        .map((m) => m.groups([1, 2, 3, 4]))
        .toList();

    expect(table, hasLength(8));
    expect([
      for (final t in Trigram.values) [t.chinese, t.pinyin, t.name, t.pattern],
    ], table);
  });

  test('numbers run from 1 to 64 and every figure appears once', () {
    expect([
      for (final h in Hexagram.all) h.number,
    ], List.generate(64, (i) => i + 1));
    expect({for (final h in Hexagram.all) h.pattern}, hasLength(64));
  });

  test('each pair is upside down, or complementary where that is the same', () {
    final complementary = <int>[];
    var upsideDown = 0;
    for (var i = 0; i < 64; i += 2) {
      final first = Hexagram.all[i].pattern;
      final second = Hexagram.all[i + 1].pattern;
      final turned = first.split('').reversed.join();
      if (turned != first) {
        expect(second, turned, reason: 'pair ${i + 1}');
        upsideDown++;
      } else {
        final opposite = [
          for (final l in first.split('')) l == '1' ? '0' : '1',
        ];
        expect(second, opposite.join(), reason: 'pair ${i + 1}');
        complementary.add(i + 1);
      }
    }
    expect(upsideDown, 28);
    expect(complementary, [1, 27, 29, 61]);
  });

  test('lines 1 to 3 are the lower trigram and 4 to 6 the upper one', () {
    final tai = Hexagram.byNumber(11);
    expect((tai.lower, tai.upper), (Trigram.heaven, Trigram.earth));
    final jie = Hexagram.byNumber(60);
    expect((jie.lower, jie.upper), (Trigram.lake, Trigram.water));
    expect(
      [for (var n = 1; n <= 6; n++) jie.isYang(n)],
      [true, true, false, false, true, false],
    );
    expect({for (final h in Hexagram.all) (h.lower, h.upper)}, hasLength(64));
  });

  test('refuses numbers and figures that do not exist', () {
    expect(() => Hexagram.byNumber(0), throwsRangeError);
    expect(() => Hexagram.byNumber(65), throwsRangeError);
    expect(() => Hexagram.fromLines([true]), throwsArgumentError);
    expect(() => Hexagram.byNumber(1).isYang(0), throwsRangeError);
    expect(() => Hexagram.byNumber(1).isYang(7), throwsRangeError);
  });
}
