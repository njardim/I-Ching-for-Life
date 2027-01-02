import 'dart:convert';

import 'models.dart';
import 'phrases.dart';

/// Gives the text of the file at a path inside `content/`.
typedef ReadContent = Future<String> Function(String path);

/// Everything the app shows in one language, with the Chinese beside it.
final class Library {
  Library._({
    required this.language,
    required this.edition,
    required this.editionWords,
    required this.edited,
    required this.editedTrigrams,
    required this.classic,
    required this.hexagrams,
    required this.trigrams,
    required this.sourceNotes,
    required this.pages,
    required this.phrases,
  });

  /// Reads all the texts of [language], with those of [edition] in place of our
  /// renderings if there is one.
  static Future<Library> load(
    ReadContent read,
    Language language, {
    Edition? edition,
  }) async {
    final code = language.code;
    Future<Json> json(String path) async =>
        jsonDecode(await read(path)) as Json;

    final classic = {
      for (final MapEntry(:key, :value)
          in ((await json('classic.json'))['hexagrams']! as Json).entries)
        int.parse(key): ClassicHexagram.fromJson(value! as Json),
    };
    final trigrams = (await json('$code/trigrams.json'))['trigrams']! as Json;
    final notes = (await json('$code/source-notes.json'))['notes']! as Json;
    final pages = await json('$code/pages.json');
    final editions = (await json('$code/editions.json'))['editions']! as Json;
    final words = {
      for (final MapEntry(key: id, :value) in editions.entries)
        id: EditionWords.fromJson(id, value! as Json),
    };
    final hexagrams = await Future.wait([
      for (final number in classic.keys)
        json('$code/hexagrams/${hexagramFile(number)}'),
    ]);
    final file = edition == null
        ? const <String, Object?>{}
        : await json('${edition.id}/${edition.languageFor(language)}.json');
    return Library._(
      language: language,
      edition: words[edition?.id],
      editionWords: words,
      edited: {
        for (final MapEntry(:key, :value) in _edited(file, 'hexagrams'))
          int.parse(key): EditionHexagram.fromJson(value),
      },
      editedTrigrams: {
        for (final MapEntry(:key, :value) in _edited(file, 'trigrams'))
          key: EditionTrigram.fromJson(value),
      },
      classic: classic,
      hexagrams: {
        for (final text in hexagrams.map(HexagramText.fromJson))
          text.number: text,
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

  /// The [kind] of texts of the [file] of an edition, if there is one, each with
  /// the language of all.
  static Iterable<MapEntry<String, Json>> _edited(Json file, String kind) =>
      (file[kind] as Json? ?? const {}).entries.map(
        (entry) => MapEntry(entry.key, {
          'language': file['language'],
          ...entry.value! as Json,
        }),
      );

  /// The editions in `editions.json`, in the order they are offered. Ours is
  /// not among them.
  static Future<List<Edition>> editions(ReadContent read) async => [
    for (final entry in jsonDecode(await read('editions.json')) as List)
      Edition.fromJson(entry as Json),
  ];

  /// The languages in `languages.json`, in the order they are offered.
  static Future<List<Language>> languages(ReadContent read) async => [
    for (final entry in jsonDecode(await read('languages.json')) as List)
      Language.fromJson(entry as Json),
  ];

  /// The language of these texts.
  final Language language;

  /// The edition that the user reads in place of ours, or null for ours.
  final EditionWords? edition;

  /// What the app says of each edition, by its `id`.
  final Map<String, EditionWords> editionWords;

  /// The hexagrams of the [edition], by number.
  final Map<int, EditionHexagram> edited;

  /// The trigrams of the [edition], by the name of the engine's `Trigram`.
  final Map<String, EditionTrigram> editedTrigrams;

  /// The full code of the language of the renderings, which an edition may not
  /// share with the rest.
  String get renderingLanguage =>
      edited.values.firstOrNull?.language ?? language.code;

  /// The Chinese of the 64 hexagrams, by number.
  final Map<int, ClassicHexagram> classic;

  /// The texts of the 64 hexagrams, by number. In a library made
  /// [withSnapshot] some may be missing: readings saved in the versions before
  /// all were written have only the Chinese.
  final Map<int, HexagramText> hexagrams;

  /// What the Chinese of a hexagram says, for who the user chose to read. Null
  /// if a library made [withSnapshot] does not have it.
  Rendering? renderingOf(int number) => edition == null
      ? hexagrams[number]?.rendering
      : edited[number]?.rendering;

  /// What a hexagram is called by who the user chose to read, with the marks of
  /// an edition. Null if a library made [withSnapshot] does not have it.
  String? nameOf(int number) => edited[number]?.name ?? hexagrams[number]?.name;

  /// Our texts of a hexagram if its interpretation may be shown: it explains our
  /// rendering, and never stands beside that of somebody else.
  HexagramText? interpretationOf(int number) =>
      edition == null ? hexagrams[number] : null;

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
      if ((edition, edited[number]) case (final edition?, final text?))
        '${edition.id}/$number': jsonEncode(text.json),
      if (_notesOf(number) case final notes when notes.isNotEmpty)
        'notes/$number': jsonEncode(notes),
    },
    for (final name in trigrams) ...{
      'trigram/$name': jsonEncode(this.trigrams[name]!.json),
      if ((edition, editedTrigrams[name]) case (final edition?, final text?))
        '${edition.id}$_trigrams/$name': jsonEncode(text.json),
    },
  };

  /// What follows the `id` of an edition in the names of its trigrams.
  static const _trigrams = '-trigram';

  Map<String, String> _notesOf(int number) => {
    for (final MapEntry(key: place, value: note) in sourceNotes.entries)
      if (place.startsWith('$number.')) place: note,
  };

  /// This library with the texts of a [snapshot] in place of its own, and with
  /// the edition that the user read then. It has nothing about any other
  /// hexagram.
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
    final edition = editionWords.values
        .where((edition) => parts.containsKey(edition.id))
        .firstOrNull;
    return Library._(
      language: language,
      edition: edition,
      editionWords: editionWords,
      edited: edition == null
          ? const {}
          : read(edition.id, int.parse, EditionHexagram.fromJson),
      editedTrigrams: edition == null
          ? const {}
          : read(
              '${edition.id}$_trigrams',
              (name) => name,
              EditionTrigram.fromJson,
            ),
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

  /// Whose texts of the hexagrams there are to read, and how they differ.
  translations,

  /// What the app is, privacy and safety.
  about,
}
