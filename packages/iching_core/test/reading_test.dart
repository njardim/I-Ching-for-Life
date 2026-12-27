import 'package:iching_core/iching_core.dart';
import 'package:test/test.dart';

Judgement _judgement(int hexagram) => Judgement(Hexagram.byNumber(hexagram));
LineStatement _line(int hexagram, int line) =>
    LineStatement(Hexagram.byNumber(hexagram), line);
AllLinesStatement _allLines(int hexagram) =>
    AllLinesStatement(Hexagram.byNumber(hexagram));

void main() {
  group('golden vectors of section 3.5', () {
    final vectors = <(List<int>, int, int, List<int>, List<Passage>)>[
      ([7, 7, 8, 8, 7, 8], 60, 60, [], [_judgement(60)]),
      ([7, 7, 8, 8, 7, 6], 60, 61, [6], [_line(60, 6)]),
      ([7, 9, 8, 8, 7, 6], 60, 42, [2, 6], [_line(60, 6)]),
      ([7, 7, 6, 8, 9, 8], 60, 11, [3, 5], [_line(60, 3)]),
      ([9, 7, 8, 8, 9, 8], 60, 7, [1, 5], [_line(60, 5)]),
      ([7, 7, 6, 8, 7, 6], 60, 9, [3, 6], [_line(60, 6)]),
      ([9, 9, 8, 6, 7, 8], 60, 45, [1, 2, 4], [_line(60, 2)]),
      ([9, 9, 6, 6, 7, 8], 60, 31, [1, 2, 3, 4], [_line(60, 6)]),
      ([9, 9, 6, 6, 9, 8], 60, 62, [1, 2, 3, 4, 5], [_line(60, 6)]),
      ([9, 9, 6, 6, 9, 6], 60, 56, [1, 2, 3, 4, 5, 6], [_judgement(56)]),
      ([9, 6, 9, 6, 9, 6], 63, 64, [1, 2, 3, 4, 5, 6], [_judgement(64)]),
      ([9, 9, 9, 8, 8, 8], 11, 2, [1, 2, 3], [_line(11, 2)]),
      (
        [9, 9, 9, 9, 9, 9],
        1,
        2,
        [1, 2, 3, 4, 5, 6],
        [_judgement(1), _judgement(2), _allLines(1)],
      ),
      (
        [6, 6, 6, 6, 6, 6],
        2,
        1,
        [1, 2, 3, 4, 5, 6],
        [_judgement(2), _judgement(1), _allLines(2)],
      ),
    ];

    for (final (values, cast, transformed, changing, prevailing) in vectors) {
      test(values.join(','), () {
        final reading = Reading.fromNumbers(values);
        expect(reading.cast.number, cast);
        expect(reading.transformed.number, transformed);
        expect(reading.changingLines, changing);
        expect(reading.prevailing, prevailing);
      });
    }
  });

  test('all 4,096 combinations give a valid reading', () {
    final seen = <String>{};
    for (var code = 0; code < 4096; code++) {
      final values = [for (var i = 0; i < 6; i++) 6 + (code >> (2 * i)) % 4];
      final reading = Reading.fromNumbers(values);
      final why = values.join(',');
      seen.add(why);

      // The lines that change are exactly those where the hexagrams differ.
      expect(reading.changingLines, [
        for (var n = 1; n <= 6; n++)
          if (reading.cast.isYang(n) != reading.transformed.isYang(n)) n,
      ], reason: why);
      for (var n = 1; n <= 6; n++) {
        expect(reading.cast.isYang(n), values[n - 1].isOdd, reason: why);
      }
      expect(reading.isStable, reading.cast == reading.transformed);

      // The table of section 3.3, stated by what the chosen text must be.
      final changing = reading.changingLines;
      switch (reading.prevailing) {
        case [Judgement(:final hexagram)]:
          expect(changing.length, anyOf(0, 6), reason: why);
          expect(hexagram, reading.transformed, reason: why);
        case [LineStatement(:final hexagram, :final line)]:
          expect(hexagram, reading.cast, reason: why);
          expect(changing.length, inInclusiveRange(1, 5), reason: why);
          expect(changing.contains(line), changing.length < 4, reason: why);
          final others = [
            for (var n = 1; n <= 6; n++)
              if (n != line && changing.contains(n) == changing.contains(line))
                n,
          ];
          if (changing.length == 2 &&
              values[line - 1] != values[others[0] - 1]) {
            expect(values[line - 1], 6, reason: why);
          } else {
            final below = others.where((n) => n < line).length;
            expect(
              below,
              changing.length == 3 ? 1 : others.length,
              reason: why,
            );
          }
        case [Judgement a, Judgement b, AllLinesStatement c]:
          expect(values.toSet(), hasLength(1), reason: why);
          expect(changing, hasLength(6), reason: why);
          expect(a.hexagram, reading.cast, reason: why);
          expect(b.hexagram, reading.transformed, reason: why);
          expect(c.hexagram, reading.cast, reason: why);
        case final other:
          fail('$why gives $other');
      }
    }
    expect(seen, hasLength(4096));
  });

  test('refuses anything that is not six values from 6 to 9', () {
    for (final bad in [
      <int>[],
      [7, 7, 7, 7, 7],
      [7, 7, 7, 7, 7, 7, 7],
      [7, 7, 7, 7, 7, 5],
      [7, 7, 7, 7, 7, 10],
    ]) {
      expect(() => Reading.fromNumbers(bad), throwsArgumentError);
    }
  });

  test('a reading cannot be altered from outside', () {
    final values = List.filled(6, LineValue.oldYang);
    final reading = Reading(values);
    values[0] = LineValue.youngYin;
    expect(reading.lines, everyElement(LineValue.oldYang));
    expect(() => reading.lines.clear(), throwsUnsupportedError);
    expect(() => reading.changingLines.clear(), throwsUnsupportedError);
    expect(() => reading.prevailing.clear(), throwsUnsupportedError);
  });

  test('only hexagrams 1 and 2 have a statement for all lines', () {
    expect(() => _allLines(3), throwsArgumentError);
  });
}
