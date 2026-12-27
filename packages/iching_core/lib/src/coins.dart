/// One side of a coin.
///
/// The inscribed side, with the four characters, is [yin]. The other is [yang].
enum CoinFace {
  /// The inscribed side, worth 2.
  yin(2),

  /// The side without the four characters, worth 3.
  yang(3);

  const CoinFace(this.points);

  /// What this side adds to the value of the line.
  final int points;
}

/// The value of one line, the sum of its three coins.
enum LineValue {
  /// Three yin: broken now, turns solid.
  oldYin(6),

  /// One yang and two yin: solid and stable.
  youngYang(7),

  /// Two yang and one yin: broken and stable.
  youngYin(8),

  /// Three yang: solid now, turns broken.
  oldYang(9);

  const LineValue(this.number);

  /// The value with this [number]. Throws an [ArgumentError] unless it is 6, 7,
  /// 8 or 9, so that a damaged record is never read as something else.
  factory LineValue.fromNumber(int number) => switch (number) {
    6 => oldYin,
    7 => youngYang,
    8 => youngYin,
    9 => oldYang,
    _ => throw ArgumentError.value(number, 'number', 'Must be 6, 7, 8 or 9'),
  };

  /// 6, 7, 8 or 9.
  final int number;

  /// Whether the line is solid in the cast hexagram.
  bool get isYang => this == youngYang || this == oldYang;

  /// Whether the line turns into its opposite.
  bool get isChanging => this == oldYin || this == oldYang;

  /// Whether the line is solid in the transformed hexagram.
  bool get becomesYang => isYang != isChanging;
}

/// Three coins thrown together, which make one line.
final class CoinThrow {
  /// The three coins, in the order they are shown. The order has no meaning.
  const CoinThrow(this.first, this.second, this.third);

  /// The first coin.
  final CoinFace first;

  /// The second coin.
  final CoinFace second;

  /// The third coin.
  final CoinFace third;

  /// The three coins as a list.
  List<CoinFace> get coins => List.unmodifiable([first, second, third]);

  /// The line these coins make.
  LineValue get line =>
      LineValue.fromNumber(first.points + second.points + third.points);
}
