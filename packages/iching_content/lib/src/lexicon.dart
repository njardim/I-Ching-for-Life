import 'models.dart';
import 'omens.dart';

/// The words that a language must not use, from `lexicon/`.
final class Lexicon {
  /// Reads a file of `lexicon/`.
  Lexicon.fromJson(Json json)
    : _forbidden = [
        for (final entry in (json['forbidden']! as List).cast<Json>())
          (wholeWords(entry['pattern']! as String), entry['use']! as String),
      ];

  final List<(RegExp, String)> _forbidden;

  /// One sentence per forbidden word in [text].
  List<String> check(String text) => [
    for (final (pattern, use) in _forbidden)
      for (final match in pattern.allMatches(text))
        '"${match[0]}" is forbidden, use $use: $text',
  ];
}
