import 'package:meta/meta.dart';

import 'coins.dart';
import 'hexagram.dart';

/// Names one text of the classic. The words themselves are in the content.
@immutable
sealed class Passage {
  const Passage(this.hexagram);

  /// The hexagram the text belongs to.
  final Hexagram hexagram;
}

/// The judgement of a hexagram.
final class Judgement extends Passage {
  /// The judgement of [hexagram].
  const Judgement(super.hexagram);

  @override
  bool operator ==(Object other) =>
      other is Judgement && other.hexagram == hexagram;

  @override
  int get hashCode => Object.hash(Judgement, hexagram);

  @override
  String toString() => '${hexagram.number} judgement';
}

/// The statement of one line.
final class LineStatement extends Passage {
  /// The statement of [line], from 1 (bottom) to 6, of [hexagram].
  const LineStatement(super.hexagram, this.line)
    : assert(line >= 1 && line <= 6);

  /// 1 (bottom) to 6 (top).
  final int line;

  @override
  bool operator ==(Object other) =>
      other is LineStatement &&
      other.hexagram == hexagram &&
      other.line == line;

  @override
  int get hashCode => Object.hash(LineStatement, hexagram, line);

  @override
  String toString() => '${hexagram.number} line $line';
}

/// 用九 of hexagram 1 or 用六 of hexagram 2, for when all six lines change alike.
final class AllLinesStatement extends Passage {
  /// The special statement of [hexagram], which is number 1 or 2.
  AllLinesStatement(super.hexagram) {
    if (hexagram.number > 2) {
      throw ArgumentError.value(hexagram, 'hexagram', 'Has no such statement');
    }
  }

  @override
  bool operator ==(Object other) =>
      other is AllLinesStatement && other.hexagram == hexagram;

  @override
  int get hashCode => Object.hash(AllLinesStatement, hexagram);

  @override
  String toString() => '${hexagram.number} all lines';
}

/// What six lines say: two hexagrams, the changing lines and the text that
/// prevails. The six values decide everything else.
final class Reading {
  /// The reading of six [lines], bottom first.
  ///
  /// Throws an [ArgumentError] unless there are exactly six.
  factory Reading(Iterable<LineValue> lines) {
    final values = List<LineValue>.unmodifiable(lines);
    if (values.length != 6) {
      throw ArgumentError.value(values, 'lines', 'Must be six lines');
    }
    return Reading._(
      values,
      Hexagram.fromLines([for (final value in values) value.isYang]),
      Hexagram.fromLines([for (final value in values) value.becomesYang]),
    );
  }

  /// The reading of six saved [numbers], each 6, 7, 8 or 9, bottom first.
  ///
  /// Throws an [ArgumentError] for anything else.
  factory Reading.fromNumbers(Iterable<int> numbers) =>
      Reading(numbers.map(LineValue.fromNumber));

  Reading._(this.lines, this.cast, this.transformed);

  /// The six values, bottom first. They are what a saved record keeps.
  final List<LineValue> lines;

  /// The present situation.
  final Hexagram cast;

  /// Where the situation tends. Equal to [cast] when [isStable].
  final Hexagram transformed;

  /// The numbers of the changing lines, from 1 (bottom) to 6, in order.
  late final List<int> changingLines = _numbersWhere((v) => v.isChanging);

  /// Whether no line changes.
  bool get isStable => changingLines.isEmpty;

  /// The text to highlight, in reading order. It is more than one only when all
  /// six lines change alike.
  ///
  /// The rules are in section 3.3 of the specification. A line that prevails
  /// always belongs to [cast], even when it is one that does not change.
  late final List<Passage> prevailing = List.unmodifiable(_prevailing());

  List<Passage> _prevailing() {
    final changing = changingLines;
    switch (changing.length) {
      case 0:
        return [Judgement(cast)];
      case 1:
        return [LineStatement(cast, changing.single)];
      case 2:
        // The upper 6 if there is one, otherwise the upper 9.
        final line = changing.lastWhere(
          (n) => lines[n - 1] == LineValue.oldYin,
          orElse: () => changing.last,
        );
        return [LineStatement(cast, line)];
      case 3:
        return [LineStatement(cast, changing[1])];
      case 4 || 5:
        final still = _numbersWhere((v) => !v.isChanging);
        return [LineStatement(cast, still.last)];
      default:
        return [
          if (lines.toSet().length == 1) ...[
            Judgement(cast),
            Judgement(transformed),
            AllLinesStatement(cast),
          ] else
            Judgement(transformed),
        ];
    }
  }

  List<int> _numbersWhere(bool Function(LineValue) test) => List.unmodifiable([
    for (final (index, value) in lines.indexed)
      if (test(value)) index + 1,
  ]);
}
