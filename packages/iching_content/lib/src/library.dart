import 'dart:convert';

import 'models.dart';
import 'phrases.dart';

/// Gives the text of the file at a path inside `content/`.
typedef ReadContent = Future<String> Function(String path);

/// The hexagrams that already have texts, in every language. Phase 4 writes the
/// other 59 and removes this list.
const List<int> writtenHexagrams = [
  ...[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
  ...[13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24],
  ...[25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36],
  ...[37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48],
  ...[49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60],
  ...[61, 62, 63, 64],
];

/// Everything the app shows in one language, with the Chinese beside it.
final class Library {
  Library._({
    required this.language,
    required this.classic,
    required this.hexagrams,
    required this.trigrams,
    required this.sourceNotes,
    required this.pages,
    required this.phrases,
  });

  /// Reads all the texts of [language].
  static Future<Library> load(ReadContent read, Language language) async {
    final code = language.code;
    Future<Json> json(String path) async =>
        jsonDecode(await read(path)) as Json;

    final classic = (await json('classic.json'))['hexagrams']! as Json;
    final trigrams = (await json('$code/trigrams.json'))['trigrams']! as Json;
    final notes = (await json('$code/source-notes.json'))['notes']! as Json;
    final pages = await json('$code/pages.json');
    return Library._(
      language: language,
      classic: {
        for (final MapEntry(:key, :value) in classic.entries)
          int.parse(key): ClassicHexagram.fromJson(value! as Json),
      },
      hexagrams: {
        for (final number in writtenHexagrams)
          number: HexagramText.fromJson(
            await json('$code/hexagrams/${hexagramFile(number)}'),
          ),
      },
      trigrams: {
        for (final MapEntry(:key, :value) in trigrams.entries)
          key: TrigramText.fromJson(value! as Json),
      },
      sourceNotes: notes.cast<String, String>(),
      pages: {
        for (final page in ContentPage.values)
          page: [
            for (final part in pages[page.name]! as List)
              PageSection.fromJson(part as Json),
          ],
      },
      phrases: Phrases.fromJson(await json('$code/interface.json')),
    );
  }

  /// The languages in `languages.json`, in the order they are offered.
  static Future<List<Language>> languages(ReadContent read) async => [
    for (final entry in jsonDecode(await read('languages.json')) as List)
      Language.fromJson(entry as Json),
  ];

  /// The language of these texts.
  final Language language;

  /// The Chinese of the 64 hexagrams, by number.
  final Map<int, ClassicHexagram> classic;

  /// The hexagrams with texts, by number. See [writtenHexagrams].
  final Map<int, HexagramText> hexagrams;

  /// The eight trigrams, by the name of the engine's `Trigram`.
  final Map<String, TrigramText> trigrams;

  /// Short notes where the old Chinese copies really differ, by place: `26.3`,
  /// `49.judgement` or `51.image`.
  final Map<String, String> sourceNotes;

  /// The longer pages.
  final Map<ContentPage, List<PageSection>> pages;

  /// The words of the interface.
  final Phrases phrases;

  /// The texts of these [hexagrams], by number, and [trigrams], by name, with
  /// their Chinese and their notes, as they are now. The journal keeps them
  /// beside a reading, each under its own name, such as `hexagram/60`.
  Map<String, String> snapshot({
    required Set<int> hexagrams,
    required Set<String> trigrams,
  }) => {
    for (final number in hexagrams) ...{
      'classic/$number': jsonEncode(classic[number]!.json),
      if (this.hexagrams[number] case final text?)
        'hexagram/$number': jsonEncode(text.json),
      if (_notesOf(number) case final notes when notes.isNotEmpty)
        'notes/$number': jsonEncode(notes),
    },
    for (final name in trigrams)
      'trigram/$name': jsonEncode(this.trigrams[name]!.json),
  };

  Map<String, String> _notesOf(int number) => {
    for (final MapEntry(key: place, value: note) in sourceNotes.entries)
      if (place.startsWith('$number.')) place: note,
  };

  /// This library with the texts of a [snapshot] in place of its own. It has
  /// nothing about any other hexagram.
  Library withSnapshot(Map<String, String> snapshot) {
    final parts = <String, Map<String, Json>>{};
    for (final MapEntry(key: name, value: body) in snapshot.entries) {
      final [kind, which] = name.split('/');
      (parts[kind] ??= {})[which] = jsonDecode(body) as Json;
    }
    Map<K, V> read<K, V>(
      String kind,
      K Function(String) key,
      V Function(Json) value,
    ) => {
      for (final MapEntry(key: which, value: json)
          in (parts[kind] ?? const {}).entries)
        key(which): value(json),
    };
    return Library._(
      language: language,
      classic: read('classic', int.parse, ClassicHexagram.fromJson),
      hexagrams: read('hexagram', int.parse, HexagramText.fromJson),
      trigrams: read('trigram', (name) => name, TrigramText.fromJson),
      sourceNotes: {
        for (final notes in (parts['notes'] ?? const {}).values)
          ...notes.cast<String, String>(),
      },
      pages: pages,
      phrases: phrases,
    );
  }
}

/// The file name of a hexagram: `01.json`.
String hexagramFile(int number) => '${number.toString().padLeft(2, '0')}.json';

/// The pages made of titled sections.
enum ContentPage {
  /// The first start, three screens at most.
  welcome,

  /// How to ask.
  asking,

  /// How it works, history and sources.
  learn,

  /// What the app is, privacy and safety.
  about,
}
