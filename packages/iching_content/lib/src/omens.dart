import 'models.dart';

/// One formula of the classic and its approved term in each language.
final class Omen {
  Omen._(this.chinese, this.tone, this.terms);

  /// The formula.
  final String chinese;

  /// `good`, `neutral` or `bad`.
  final String tone;

  /// The approved term by language code.
  final Map<String, String> terms;

  @override
  String toString() => chinese;
}

/// The closed table of formulas in `omens.json`.
///
/// It compares the Chinese with a rendering, so that an omen can never be lost,
/// added or reversed on the way.
final class OmenTable {
  /// Reads `omens.json`.
  OmenTable.fromJson(Json json)
    : omens = [
        for (final entry in (json['formulas']! as List).cast<Json>())
          Omen._(entry['zh']! as String, entry['tone']! as String, {
            for (final MapEntry(:key, :value) in entry.entries)
              if (key.contains('-')) key: value! as String,
          }),
      ],
      _stems = {
        for (final MapEntry(:key, :value) in (json['stems']! as Json).entries)
          key: _words((value! as List).cast<String>().join('|')),
      },
      _ignored = {
        for (final entry in (json['exceptions']! as List).cast<Json>())
          entry['place']! as String: entry['ignore']! as String,
      };

  /// All formulas.
  final List<Omen> omens;

  final Map<String, RegExp> _stems;
  final Map<String, String> _ignored;

  /// The formulas in a Chinese text, in order, longest first.
  List<Omen> inChinese(String text, {String? place}) {
    var plain = text.replaceAll(RegExp('[，。；：！？、]'), '');
    if (_ignored[place] case final ignored?) {
      if (!plain.contains(ignored)) {
        throw StateError('The exception for $place is not in its text');
      }
      plain = plain.replaceAll(ignored, '');
    }
    return _scan(plain, (omen) => omen.chinese).$1;
  }

  /// Compares the [chinese] of a [place] with its [rendering].
  ///
  /// Gives one sentence per problem, and nothing when they agree.
  List<String> compare({
    required String place,
    required String chinese,
    required String rendering,
    required String language,
  }) {
    final expected = inChinese(chinese, place: place);
    final (found, rest) = _scan(
      rendering.toLowerCase(),
      (omen) => omen.terms[language]!,
      words: true,
    );
    final left = _stems[language]!.allMatches(rest).map((m) => m[0]);
    return [
      if (expected.join(' ') != found.join(' '))
        '$language $place: the Chinese has $expected and the rendering has '
            '$found: $rendering',
      for (final word in left)
        '$language $place: "$word" is not part of an approved term: $rendering',
    ];
  }

  static final _letter = RegExp(r'\p{L}', unicode: true);

  /// The formulas in [text], in order, and what is left without them.
  ///
  /// A term counts only as whole words: "culpado" is not "culpa". Chinese is
  /// written without spaces, so there a formula counts wherever it stands.
  (List<Omen>, String) _scan(
    String text,
    String Function(Omen) term, {
    bool words = false,
  }) {
    bool stands(int from, int to) =>
        !words ||
        (from == 0 || !_letter.hasMatch(text[from - 1])) &&
            (to == text.length || !_letter.hasMatch(text[to]));
    final byLength = [...omens]
      ..sort((a, b) => term(b).length.compareTo(term(a).length));
    final found = <Omen>[];
    final rest = StringBuffer();
    var i = 0;
    scan:
    while (i < text.length) {
      for (final omen in byLength) {
        final end = i + term(omen).length;
        if (text.startsWith(term(omen), i) && stands(i, end)) {
          found.add(omen);
          rest.write(' ');
          i = end;
          continue scan;
        }
      }
      rest.write(text[i]);
      i++;
    }
    return (found, rest.toString());
  }
}

RegExp _words(String pattern) => wholeWords(pattern);

/// A pattern over whole words that knows accented letters, which `\b` and `\w`
/// do not.
RegExp wholeWords(String pattern) => RegExp(
  '(?<![\\p{L}\\p{N}])(?:${pattern.replaceAll(r'\w', r'\p{L}')})'
  '(?![\\p{L}\\p{N}])',
  caseSensitive: false,
  unicode: true,
);
