import 'dart:math';

import 'package:iching_core/iching_core.dart';
import 'package:test/test.dart';

/// Gives the bits of [code], lowest first, and counts them. Anything but
/// [nextBool] fails, so the engine can only take one bit per coin.
final class _Bits implements Random {
  _Bits(this.code);

  final int code;
  int drawn = 0;

  @override
  bool nextBool() => (code >> drawn++).isOdd;

  @override
  Object? noSuchMethod(Invocation invocation) =>
      fail('The engine called ${invocation.memberName}');
}

Reading _cast(Random source) {
  final casting = VirtualCasting.withSource(source);
  while (!casting.isComplete) {
    casting.throwCoins();
  }
  return casting.read();
}

/// Pearson's statistic for [observed] against the [expected] counts.
double _chiSquare(Iterable<int> observed, Iterable<num> expected) {
  var sum = 0.0;
  final expectations = expected.iterator;
  for (final count in observed) {
    expectations.moveNext();
    sum += pow(count - expectations.current, 2) / expectations.current;
  }
  return sum;
}

void main() {
  group('coins', () {
    test('the inscribed side is yin and worth 2, the other yang and 3', () {
      expect(CoinFace.yin.points, 2);
      expect(CoinFace.yang.points, 3);
    });

    test('three coins make the line of the table in section 3.1', () {
      const yin = CoinFace.yin, yang = CoinFace.yang;
      LineValue line(CoinFace a, CoinFace b, CoinFace c) =>
          CoinThrow(a, b, c).line;

      expect(line(yin, yin, yin), LineValue.oldYin);
      for (final (a, b, c) in [
        (yang, yin, yin),
        (yin, yang, yin),
        (yin, yin, yang),
      ]) {
        expect(line(a, b, c), LineValue.youngYang);
      }
      for (final (a, b, c) in [
        (yin, yang, yang),
        (yang, yin, yang),
        (yang, yang, yin),
      ]) {
        expect(line(a, b, c), LineValue.youngYin);
      }
      expect(line(yang, yang, yang), LineValue.oldYang);
    });

    test('each value has the line and the change of section 3.1', () {
      expect(
        [
          for (final v in LineValue.values)
            (v.number, v.isYang, v.isChanging, v.becomesYang),
        ],
        [
          (6, false, true, true),
          (7, true, false, true),
          (8, false, false, false),
          (9, true, true, false),
        ],
      );
    });
  });

  group('virtual coins', () {
    test('each throw draws its three bits at that moment and no others', () {
      final source = _Bits(0x2A5F3);
      final casting = VirtualCasting.withSource(source);
      expect(source.drawn, 0);
      for (var n = 1; n <= 6; n++) {
        casting.throwCoins();
        expect(source.drawn, 3 * n);
      }
      casting.read();
      expect(source.drawn, 18);
    });

    test('lines grow from the bottom and earlier ones never change', () {
      final casting = VirtualCasting.withSource(Random(1));
      var before = <CoinThrow>[];
      for (var n = 1; n <= 6; n++) {
        expect(casting.isComplete, isFalse);
        expect(casting.read, throwsStateError);
        final thrown = casting.throwCoins();
        expect(casting.throws, [...before, thrown]);
        before = casting.throws;
      }
      expect(casting.isComplete, isTrue);
      expect(casting.read().lines, [for (final t in before) t.line]);
    });

    test('there is no seventh throw, before or after reading', () {
      final casting = VirtualCasting.withSource(Random(1));
      for (var n = 1; n <= 6; n++) {
        casting.throwCoins();
      }
      expect(casting.throwCoins, throwsStateError);
      final reading = casting.read();
      expect(casting.isRead, isTrue);
      expect(casting.throwCoins, throwsStateError);
      expect(casting.read(), same(reading));
      expect(() => casting.throws.clear(), throwsUnsupportedError);
    });
  });

  group('real coins', () {
    void enter(RealCasting casting, int line, List<CoinFace> faces) {
      for (final (index, face) in faces.indexed) {
        casting.setFace(face, line: line, coin: index + 1);
      }
    }

    const oldYin = [CoinFace.yin, CoinFace.yin, CoinFace.yin];
    const oldYang = [CoinFace.yang, CoinFace.yang, CoinFace.yang];

    test('an empty coin is never taken for a side', () {
      final casting = RealCasting();
      expect(casting.faceOf(line: 1, coin: 1), isNull);
      casting
        ..setFace(CoinFace.yin, line: 1, coin: 1)
        ..setFace(CoinFace.yin, line: 1, coin: 3);
      expect(casting.throws, isEmpty);
      casting.setFace(CoinFace.yin, line: 1, coin: 2);
      expect(casting.throws.single.line, LineValue.oldYin);
    });

    test('Read needs six lines, entered from the bottom', () {
      final casting = RealCasting();
      expect(
        () => casting.setFace(CoinFace.yin, line: 2, coin: 1),
        throwsStateError,
      );
      for (var n = 1; n <= 6; n++) {
        expect(casting.isComplete, isFalse);
        expect(casting.read, throwsStateError);
        enter(casting, n, n.isOdd ? oldYang : oldYin);
      }
      expect(casting.isComplete, isTrue);
      expect(casting.read().cast.number, 63);
    });

    test('every coin can be corrected until Read, and none after', () {
      final casting = RealCasting();
      for (var n = 1; n <= 6; n++) {
        enter(casting, n, oldYin);
      }
      for (var n = 1; n <= 6; n++) {
        enter(casting, n, oldYang);
      }
      casting.setFace(CoinFace.yin, line: 2, coin: 3);
      expect(casting.faceOf(line: 2, coin: 3), CoinFace.yin);

      final reading = casting.read();
      expect([for (final l in reading.lines) l.number], [9, 8, 9, 9, 9, 9]);
      expect(
        () => casting.setFace(CoinFace.yang, line: 2, coin: 3),
        throwsStateError,
      );
      expect(casting.read(), same(reading));
    });

    test('refuses lines and coins that do not exist', () {
      final casting = RealCasting();
      for (final (line, coin) in [(0, 1), (7, 1), (1, 0), (1, 4)]) {
        expect(() => casting.faceOf(line: line, coin: coin), throwsRangeError);
        expect(
          () => casting.setFace(CoinFace.yin, line: line, coin: coin),
          throwsRangeError,
        );
      }
    });
  });

  group('chances', () {
    test('all 262,144 falls of 18 coins give the exact chances', () {
      final changes = List.filled(7, 0);
      final values = List.filled(4, 0);
      final hexagrams = List.filled(64, 0);
      for (var code = 0; code < 1 << 18; code++) {
        final reading = _cast(_Bits(code));
        changes[reading.changingLines.length]++;
        hexagrams[reading.cast.number - 1]++;
        for (final value in reading.lines) {
          values[value.index]++;
        }
      }
      // 64 falls for each chance in 4,096.
      expect(
        [for (final count in changes) count / 64],
        [729, 1458, 1215, 540, 135, 18, 1],
      );
      // 6, 7, 8 and 9 come 1, 3, 3 and 1 times in 8.
      const eighth = 6 * (1 << 18) ~/ 8;
      expect(values, [eighth, 3 * eighth, 3 * eighth, eighth]);
      expect(hexagrams, everyElement(1 << 12));
    });

    test('200,000 simulated readings follow those chances', () {
      // Seeded, so it gives the same answer every time. The limits are the
      // 99.9% points of chi-square for 6, 18 and 63 degrees of freedom.
      const readings = 200000;
      final source = Random(64);
      final changes = List.filled(7, 0);
      final values = List.filled(24, 0);
      final hexagrams = List.filled(64, 0);
      for (var i = 0; i < readings; i++) {
        final reading = _cast(source);
        changes[reading.changingLines.length]++;
        hexagrams[reading.cast.number - 1]++;
        for (final (line, value) in reading.lines.indexed) {
          values[4 * line + value.index]++;
        }
      }
      expect(
        _chiSquare(changes, [
          for (final chance in [729, 1458, 1215, 540, 135, 18, 1])
            readings * chance / 4096,
        ]),
        lessThan(22.46),
      );
      expect(
        _chiSquare(values, [
          for (var line = 1; line <= 6; line++)
            for (final chance in [1, 3, 3, 1]) readings * chance / 8,
        ]),
        lessThan(42.31),
      );
      expect(
        _chiSquare(hexagrams, List.filled(64, readings / 64)),
        lessThan(103.44),
      );
    });
  });
}
