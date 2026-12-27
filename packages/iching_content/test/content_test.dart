import 'dart:convert';
import 'dart:io';

import 'package:iching_content/iching_content.dart';
import 'package:iching_content/validation.dart';
import 'package:iching_core/iching_core.dart';
import 'package:test/test.dart';

const _root = '../../content';

Future<String> read(String path) => File('$_root/$path').readAsString();

Json json(String path) =>
    jsonDecode(File('$_root/$path').readAsStringSync()) as Json;

final _places = RegExp(r'\{(\w+)\}');

Future<void> main() async {
  final languages = await Library.languages(read);
  final omens = OmenTable.fromJson(json('omens.json'));
  final libraries = {
    for (final language in languages)
      language.code: await Library.load(read, language),
  };

  test('the languages have full codes and folders of their own', () {
    expect(languages.map((l) => l.code), ['pt-PT', 'en-GB']);
    for (final language in languages) {
      expect(language.code, matches(RegExp(r'^[a-z]{2,3}-[A-Z]{2}$')));
    }
    final folders = Directory(_root)
        .listSync()
        .whereType<Directory>()
        .map((folder) => folder.uri.pathSegments.reversed.elementAt(1))
        .where((name) => name.contains('-'));
    expect(folders.toSet(), languages.map((l) => l.code).toSet());
  });

  test('every folder of texts is bundled, and the checks are not', () {
    final pubspec = File('$_root/pubspec.yaml').readAsStringSync();
    final bundled = RegExp(
      r'^    - (\S+)$',
      multiLine: true,
    ).allMatches(pubspec).map((m) => m[1]!).toSet();
    expect(bundled, {
      'classic.json',
      'languages.json',
      for (final language in languages) ...[
        '${language.code}/',
        '${language.code}/hexagrams/',
      ],
    });
  });

  test('the Chinese has 64 hexagrams, and the engine names them the same', () {
    final classic = libraries.values.first.classic;
    expect(classic.keys, [for (var n = 1; n <= 64; n++) n]);
    for (final MapEntry(key: number, value: text) in classic.entries) {
      final hexagram = Hexagram.byNumber(number);
      expect(text.lines, hasLength(6), reason: '$number');
      expect(text.allLines != null, number <= 2, reason: '$number');
      expect(text.image, contains(RegExp('君子以|先王以|后以|后不|大人以|上以')));
      expect(
        text.judgement,
        contains(hexagram.chinese),
        reason: '$hexagram',
        // Four classics begin with the name inside the sentence.
      );
    }
  });

  for (final language in languages) {
    group(language.code, () {
      final library = libraries[language.code]!;
      final lexicon = Lexicon.fromJson(json('lexicon/${language.code}.json'));

      test('has the hexagrams it should, each in its file', () {
        final files = Directory('$_root/${language.code}/hexagrams')
            .listSync()
            .map((file) => file.uri.pathSegments.last);
        expect(files.toSet(), writtenHexagrams.map(hexagramFile).toSet());
        for (final MapEntry(key: number, value: text)
            in library.hexagrams.entries) {
          final file = json(
            '${language.code}/hexagrams/${hexagramFile(number)}',
          );
          expect(file.keys, [
            ...['number', 'language', 'status', 'name', 'judgement', 'image'],
            ...['essence', 'reading', 'questions', 'lines'],
            if (number <= 2) 'allLines',
          ]);
          expect(text.number, number);
          expect(text.language, language.code);
          expect(
            text.status.index,
            greaterThanOrEqualTo(language.status.index),
            reason: 'hexagram $number holds the whole language back',
          );
        }
      });

      for (final number in writtenHexagrams) {
        test('hexagram $number: omens, lengths and sources', () {
          final problems = checkHexagram(
            library.hexagrams[number]!,
            library.classic[number]!,
            omens,
          );
          expect(problems, isEmpty, reason: problems.join('\n'));
        });
      }

      test('the eight trigrams', () {
        expect(
          library.trigrams.keys.toSet(),
          Trigram.values.map((trigram) => trigram.name).toSet(),
        );
        final problems = [
          for (final MapEntry(:key, :value) in library.trigrams.entries)
            ...checkBasis(value.basis, key),
        ];
        expect(problems, isEmpty);
      });

      test('the notes on the sources stand on places that exist', () {
        for (final place in library.sourceNotes.keys) {
          final [number, unit] = place.split('.');
          expect(library.classic, contains(int.parse(number)));
          expect(unit, matches(RegExp(r'^([1-6]|all|judgement|image)$')));
        }
        expect(
          library.sourceNotes.keys.toSet(),
          libraries.values.first.sourceNotes.keys.toSet(),
        );
      });

      test('the interface is complete', () {
        final phrases = json('${language.code}/interface.json');
        final keys = (phrases['phrases']! as Json).keys.toSet();
        expect(keys, Phrase.values.map((phrase) => phrase.name).toSet());
        expect(library.phrases.months.toSet(), hasLength(12));
        expect(library.phrases.weekdays.toSet(), hasLength(7));
        expect(library.phrases.weekdayInitials, hasLength(7));
        // The same blanks to fill in as in the first language.
        for (final phrase in Phrase.values) {
          Set<String> blanks(Library l) =>
              _places.allMatches(l.phrases(phrase)).map((m) => m[1]!).toSet();
          expect(blanks(library), blanks(libraries.values.first));
        }
      });

      test('the pages are complete and safety is among them', () {
        for (final page in ContentPage.values) {
          expect(
            library.pages[page],
            hasLength(libraries.values.first.pages[page]!.length),
          );
        }
        expect(library.pages[ContentPage.welcome], hasLength(3));
        expect(
          library.pages[ContentPage.about]!.expand((s) => s.paragraphs),
          contains(contains(RegExp('emergência|emergency'))),
        );
      });

      test('no forbidden word and no careless typing', () {
        final files = Directory('$_root/${language.code}')
            .listSync(recursive: true)
            .whereType<File>();
        final problems = [
          for (final file in files)
            ...checkWording(
              jsonDecode(file.readAsStringSync()) as Json,
              lexicon,
              file.path.split('content/').last,
            ),
        ];
        expect(problems, isEmpty, reason: problems.join('\n'));
      });
    });
  }
}
