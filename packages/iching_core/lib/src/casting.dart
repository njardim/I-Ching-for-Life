import 'dart:math';

import 'package:meta/meta.dart';

import 'coins.dart';
import 'reading.dart';

/// How many lines a hexagram has, and so how many throws make a reading.
const int lineCount = 6;

/// How many coins make a line.
const int coinsPerThrow = 3;

/// A consultation in progress: six throws, from the bottom line to the top.
///
/// It lives in memory only. Once [read] is called it is closed for good.
sealed class Casting {
  Reading? _reading;

  /// The finished throws, bottom line first.
  List<CoinThrow> get throws;

  /// Whether all six lines exist. The app offers Read only then.
  bool get isComplete => throws.length == lineCount;

  /// Whether the reading was already made. Nothing can change afterwards.
  bool get isRead => _reading != null;

  /// Closes the casting and gives its reading, always the same one.
  ///
  /// Throws a [StateError] while a line is missing.
  Reading read() {
    if (!isComplete) {
      throw StateError('Only ${throws.length} of $lineCount lines exist');
    }
    return _reading ??= Reading([for (final t in throws) t.line]);
  }

  void _checkOpen() {
    if (isRead) throw StateError('The reading was already made');
  }
}

/// A casting with virtual coins.
///
/// Each coin is one bit of the system's secure random source, drawn at the
/// moment of its throw. The class takes nothing from outside, so no question,
/// date, setting or animation can reach the result, and it has no way to undo
/// or repeat a throw.
final class VirtualCasting extends Casting {
  /// A new casting, with no line yet.
  ///
  /// Throws an [UnsupportedError] if the system has no secure source. That must
  /// reach the user as an error: never replace the source with a weaker one.
  VirtualCasting() : this.withSource(Random.secure());

  /// A casting with a known source, for tests only: static analysis refuses it
  /// anywhere else.
  @visibleForTesting
  VirtualCasting.withSource(this.source);

  /// Where the coins come from, visible so that a test can check it.
  @visibleForTesting
  final Random source;

  final List<CoinThrow> _throws = [];

  @override
  List<CoinThrow> get throws => List.unmodifiable(_throws);

  /// Throws three coins and adds the next line.
  ///
  /// Throws a [StateError] when the six lines already exist.
  CoinThrow throwCoins() {
    _checkOpen();
    if (isComplete) throw StateError('All $lineCount lines already exist');
    final result = CoinThrow(_toss(), _toss(), _toss());
    _throws.add(result);
    return result;
  }

  CoinFace _toss() => source.nextBool() ? CoinFace.yang : CoinFace.yin;
}

/// A casting with the user's own coins, entered by hand.
///
/// Any coin can be corrected until [read]. A coin nobody entered stays empty
/// and is never taken for a side.
final class RealCasting extends Casting {
  final List<List<CoinFace?>> _faces = List.generate(
    lineCount,
    (_) => List.filled(coinsPerThrow, null),
  );

  @override
  List<CoinThrow> get throws => List.unmodifiable([
    for (final line in _faces)
      if (line case [final a?, final b?, final c?]) CoinThrow(a, b, c),
  ]);

  /// The side entered for a coin, or null while it is empty.
  ///
  /// [line] runs from 1 (bottom) to 6 and [coin] from 1 to 3.
  CoinFace? faceOf({required int line, required int coin}) {
    _checkPlace(line, coin);
    return _faces[line - 1][coin - 1];
  }

  /// Enters or corrects one coin.
  ///
  /// Lines grow from the bottom: throws a [StateError] if the line below still
  /// has an empty coin, or if the reading was already made.
  void setFace(CoinFace face, {required int line, required int coin}) {
    _checkPlace(line, coin);
    _checkOpen();
    if (line > 1 && _faces[line - 2].contains(null)) {
      throw StateError('Line ${line - 1} is not finished');
    }
    _faces[line - 1][coin - 1] = face;
  }

  static void _checkPlace(int line, int coin) {
    RangeError.checkValueInInterval(line, 1, lineCount, 'line');
    RangeError.checkValueInInterval(coin, 1, coinsPerThrow, 'coin');
  }
}
