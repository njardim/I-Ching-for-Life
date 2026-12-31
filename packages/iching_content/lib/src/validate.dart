import 'lexicon.dart';
import 'models.dart';
import 'omens.dart';

/// How many words each unit may have (specification 6.3), least and most.
const (int, int) essenceWords = (40, 70),
    lineEssenceWords = (45, 70),
    readingWords = (150, 200);

/// Checks one hexagram in one language against its Chinese.
///
/// Gives one sentence per problem, and nothing when all is well.
List<String> checkHexagram(
  HexagramText text,
  ClassicHexagram classic,
  OmenTable omens,
) {
  final n = text.number;
  final place = '${text.language} $n';
  String? words(String what, Iterable<Explained> parts, (int, int) limits) {
    final count = countWords(parts.map((part) => part.text).join(' '));
    final (least, most) = limits;
    return count < least || count > most
        ? '$place $what: $count words, must be $least to $most'
        : null;
  }

  List<String> compare(String unit, String chinese, String rendering) =>
      omens.compare(
        place: '$n.$unit',
        chinese: chinese,
        rendering: rendering,
        language: text.language,
      );

  final lines = {
    for (final (index, line) in text.lines.indexed) '${index + 1}': line,
    'all': ?text.allLines,
  };
  final chineseLines = [...classic.lines, ?classic.allLines];
  return [
    if (lines.length != chineseLines.length)
      '$place: ${lines.length} lines, the Chinese has ${chineseLines.length}'
    else
      for (final (index, MapEntry(key: unit, value: line))
          in lines.entries.indexed) ...[
        ...compare(unit, chineseLines[index], line.rendering),
        ?words('line $unit', [line.essence], lineEssenceWords),
      ],
    ...compare('judgement', classic.judgement, text.judgement),
    ...compare('image', classic.image, text.image),
    ?words('essence', [text.essence], essenceWords),
    ?words('reading', text.reading, readingWords),
    if (text.questions.length != 3) '$place: not three questions',
    for (final question in text.questions)
      if (!question.endsWith('?')) '$place: not a question: $question',
    for (final part in [
      text.essence,
      ...text.reading,
      for (final line in lines.values) line.essence,
    ])
      ...checkBasis(part.basis, place, hexagram: n),
  ];
}

final _basis = RegExp(
  r'^(?:zh:shuogua\.\d+'
  r'|(?:zh|zhengyi|legge|wilhelm):(\d+)(?:\.(?:judgement|image|tuan|wenyan'
  r'|(?:[1-6]|all)(?:\.small)?))?)$',
);

/// Checks that a paragraph names its sources, and names them well.
List<String> checkBasis(List<String> basis, String place, {int? hexagram}) => [
  if (basis.isEmpty) '$place: a paragraph with no basis',
  if (!basis.any((source) => source.startsWith('zh:')))
    '$place: no Chinese among $basis',
  for (final source in basis)
    if (_basis.firstMatch(source) case final match?) ...[
      if (match[1] != null && hexagram != null && match[1] != '$hexagram')
        '$place: $source is about another hexagram',
    ] else
      '$place: unknown source $source',
];

final _pageBasis = RegExp(
  r'^(?:app|spec:\d+\.\d+|(?:zh|zhengyi):xugua|zh:xici[12]\.\d+'
  r'|(?:legge|wilhelm):pdf\.\d+)$',
);

/// Checks that a section of Learn names its sources, and names them well.
///
/// Besides those of a hexagram it may name the commentaries on the whole book,
/// a page of the scan of Legge or of Wilhelm's first volume, a section of the
/// specification, or `app`, for what the app itself does.
List<String> checkPageBasis(List<String> basis, String place) => [
  if (basis.isEmpty) '$place: a section with no basis',
  for (final source in basis)
    if (!_basis.hasMatch(source) && !_pageBasis.hasMatch(source))
      '$place: unknown source $source',
];

/// Checks every text inside [json], whatever its shape: forbidden words and
/// careless typing.
List<String> checkWording(Json json, Lexicon lexicon, String file) => [
  for (final text in _texts(json)) ...[
    for (final problem in lexicon.check(text)) '$file: $problem',
    if (text.trim() != text || text.contains('  ')) '$file: spaces: $text',
    if (text.contains(RegExp('["\'—–]')))
      '$file: straight quotes or a dash: $text',
  ],
];

/// The texts a user sees: everything but keys, codes and sources.
Iterable<String> _texts(Object? json) sync* {
  switch (json) {
    case final String text:
      yield text;
    case final List<Object?> list:
      yield* list.expand(_texts);
    case final Json object:
      for (final MapEntry(:key, :value) in object.entries) {
        if (!const {'language', 'status', 'basis'}.contains(key)) {
          yield* _texts(value);
        }
      }
  }
}

/// The number of words in [text].
int countWords(String text) => RegExp(
  r"[\p{L}\p{N}]+(?:[-’][\p{L}\p{N}]+)*",
  unicode: true,
).allMatches(text).length;
