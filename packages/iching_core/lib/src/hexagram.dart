/// One of the eight figures of three lines.
enum Trigram {
  /// 乾 Qián, heaven.
  heaven('乾', 'Qián', '111'),

  /// 兌 Duì, lake.
  lake('兌', 'Duì', '110'),

  /// 離 Lí, fire.
  fire('離', 'Lí', '101'),

  /// 震 Zhèn, thunder.
  thunder('震', 'Zhèn', '100'),

  /// 巽 Xùn, wind.
  wind('巽', 'Xùn', '011'),

  /// 坎 Kǎn, water.
  water('坎', 'Kǎn', '010'),

  /// 艮 Gèn, mountain.
  mountain('艮', 'Gèn', '001'),

  /// 坤 Kūn, earth.
  earth('坤', 'Kūn', '000');

  const Trigram(this.chinese, this.pinyin, this.pattern);

  /// Its Chinese name.
  final String chinese;

  /// Its name in pinyin.
  final String pinyin;

  /// Its lines from bottom to top, 1 for yang and 0 for yin.
  final String pattern;

  static final Map<String, Trigram> _byPattern = {
    for (final trigram in values) trigram.pattern: trigram,
  };
}

/// One of the 64 hexagrams. There is a single instance of each.
final class Hexagram {
  const Hexagram._(this.number, this.chinese, this.pinyin, this.pattern);

  /// The hexagram with this [number] in King Wen's order, from 1 to 64.
  factory Hexagram.byNumber(int number) {
    RangeError.checkValueInInterval(number, 1, 64, 'number');
    return all[number - 1];
  }

  /// The hexagram with these six lines, bottom first, true for yang.
  factory Hexagram.fromLines(Iterable<bool> lines) {
    final pattern = [for (final yang in lines) yang ? '1' : '0'].join();
    return _byPattern[pattern] ??
        (throw ArgumentError.value(pattern, 'lines', 'Must be six lines'));
  }

  /// Its number in King Wen's order, from 1 to 64.
  final int number;

  /// Its Chinese name.
  final String chinese;

  /// Its name in pinyin.
  final String pinyin;

  /// Its lines from bottom to top, 1 for yang and 0 for yin.
  final String pattern;

  /// Lines 1 to 3.
  Trigram get lower => Trigram._byPattern[pattern.substring(0, 3)]!;

  /// Lines 4 to 6.
  Trigram get upper => Trigram._byPattern[pattern.substring(3)]!;

  /// Whether [line], from 1 (bottom) to 6, is solid.
  bool isYang(int line) {
    RangeError.checkValueInInterval(line, 1, 6, 'line');
    return pattern[line - 1] == '1';
  }

  @override
  String toString() => '$number $chinese';

  static final Map<String, Hexagram> _byPattern = {
    for (final hexagram in all) hexagram.pattern: hexagram,
  };

  /// The 64 hexagrams in King Wen's order. The table is a copy of section 3.4
  /// of the specification, and a test compares the two.
  static const List<Hexagram> all = [
    Hexagram._(1, '乾', 'Qián', '111111'),
    Hexagram._(2, '坤', 'Kūn', '000000'),
    Hexagram._(3, '屯', 'Zhūn', '100010'),
    Hexagram._(4, '蒙', 'Méng', '010001'),
    Hexagram._(5, '需', 'Xū', '111010'),
    Hexagram._(6, '訟', 'Sòng', '010111'),
    Hexagram._(7, '師', 'Shī', '010000'),
    Hexagram._(8, '比', 'Bǐ', '000010'),
    Hexagram._(9, '小畜', 'Xiǎo Chù', '111011'),
    Hexagram._(10, '履', 'Lǚ', '110111'),
    Hexagram._(11, '泰', 'Tài', '111000'),
    Hexagram._(12, '否', 'Pǐ', '000111'),
    Hexagram._(13, '同人', 'Tóng Rén', '101111'),
    Hexagram._(14, '大有', 'Dà Yǒu', '111101'),
    Hexagram._(15, '謙', 'Qiān', '001000'),
    Hexagram._(16, '豫', 'Yù', '000100'),
    Hexagram._(17, '隨', 'Suí', '100110'),
    Hexagram._(18, '蠱', 'Gǔ', '011001'),
    Hexagram._(19, '臨', 'Lín', '110000'),
    Hexagram._(20, '觀', 'Guān', '000011'),
    Hexagram._(21, '噬嗑', 'Shì Hé', '100101'),
    Hexagram._(22, '賁', 'Bì', '101001'),
    Hexagram._(23, '剝', 'Bō', '000001'),
    Hexagram._(24, '復', 'Fù', '100000'),
    Hexagram._(25, '无妄', 'Wú Wàng', '100111'),
    Hexagram._(26, '大畜', 'Dà Chù', '111001'),
    Hexagram._(27, '頤', 'Yí', '100001'),
    Hexagram._(28, '大過', 'Dà Guò', '011110'),
    Hexagram._(29, '坎', 'Kǎn', '010010'),
    Hexagram._(30, '離', 'Lí', '101101'),
    Hexagram._(31, '咸', 'Xián', '001110'),
    Hexagram._(32, '恆', 'Héng', '011100'),
    Hexagram._(33, '遯', 'Dùn', '001111'),
    Hexagram._(34, '大壯', 'Dà Zhuàng', '111100'),
    Hexagram._(35, '晉', 'Jìn', '000101'),
    Hexagram._(36, '明夷', 'Míng Yí', '101000'),
    Hexagram._(37, '家人', 'Jiā Rén', '101011'),
    Hexagram._(38, '睽', 'Kuí', '110101'),
    Hexagram._(39, '蹇', 'Jiǎn', '001010'),
    Hexagram._(40, '解', 'Xiè', '010100'),
    Hexagram._(41, '損', 'Sǔn', '110001'),
    Hexagram._(42, '益', 'Yì', '100011'),
    Hexagram._(43, '夬', 'Guài', '111110'),
    Hexagram._(44, '姤', 'Gòu', '011111'),
    Hexagram._(45, '萃', 'Cuì', '000110'),
    Hexagram._(46, '升', 'Shēng', '011000'),
    Hexagram._(47, '困', 'Kùn', '010110'),
    Hexagram._(48, '井', 'Jǐng', '011010'),
    Hexagram._(49, '革', 'Gé', '101110'),
    Hexagram._(50, '鼎', 'Dǐng', '011101'),
    Hexagram._(51, '震', 'Zhèn', '100100'),
    Hexagram._(52, '艮', 'Gèn', '001001'),
    Hexagram._(53, '漸', 'Jiàn', '001011'),
    Hexagram._(54, '歸妹', 'Guī Mèi', '110100'),
    Hexagram._(55, '豐', 'Fēng', '101100'),
    Hexagram._(56, '旅', 'Lǚ', '001101'),
    Hexagram._(57, '巽', 'Xùn', '011011'),
    Hexagram._(58, '兌', 'Duì', '110110'),
    Hexagram._(59, '渙', 'Huàn', '010011'),
    Hexagram._(60, '節', 'Jié', '110010'),
    Hexagram._(61, '中孚', 'Zhōng Fú', '110011'),
    Hexagram._(62, '小過', 'Xiǎo Guò', '001100'),
    Hexagram._(63, '既濟', 'Jì Jì', '101010'),
    Hexagram._(64, '未濟', 'Wèi Jì', '010101'),
  ];
}
