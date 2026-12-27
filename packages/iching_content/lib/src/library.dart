import 'dart:convert';

import 'models.dart';
import 'phrases.dart';

/// Gives the text of the file at a path inside `content/`.
typedef ReadContent = Future<String> Function(String path);

/// The hexagrams that already have texts, in every language. Phase 4 writes the
/// other 59 and removes this list.
const List<int> writtenHexagrams = [1, 2, 11, 12, 60];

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
