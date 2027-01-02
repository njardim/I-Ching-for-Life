import 'dart:convert';
import 'dart:io';

import 'package:iching_content/iching_content.dart';
import 'package:iching_content/validation.dart';
import 'package:iching_core/iching_core.dart';
import 'package:test/test.dart';

const _root = '../../content';

/// What stands between quotation marks, English or Portuguese.
final _quotation = RegExp('[“«](.+?)[”»]');

Future<String> read(String path) => File('$_root/$path').readAsString();

Json json(String path) =>
    jsonDecode(File('$_root/$path').readAsStringSync()) as Json;

final _places = RegExp(r'\{(\w+)\}');

Future<void> main() async {
  final languages = await Library.languages(read);
  final editions = await Library.editions(read);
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
      'editions.json',
      for (final edition in editions) '${edition.id}/',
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

  test('what Learn says that we counted in the Chinese is so', () {
    final classic = libraries.values.first.classic;
    // How many lines at each place, from 1 to 6, have the word.
    List<int> places(String word) => [
      for (var line = 0; line < 6; line++)
        classic.values.where((text) => text.lines[line].contains(word)).length,
    ];
    // The places from the one that has the word most often.
    List<int> order(String word) {
      final counts = places(word);
      return [1, 2, 3, 4, 5, 6]
        ..sort((a, b) => counts[b - 1].compareTo(counts[a - 1]));
    }

    expect(order('吉').take(2), [5, 2]);
    expect(order('厲').first, 3);
    expect(order('凶').take(2), [6, 3]);

    final lines = [for (final text in classic.values) ...text.lines];
    final danger = lines.where((line) => line.contains('厲'));
    final both = danger.where((line) => line.contains('无咎'));
    expect(both.length / danger.length, inInclusiveRange(.28, 1 / 3));

    final yin = [
      for (final MapEntry(key: number, value: text) in classic.entries) ...[
        if ((text.judgement + (text.allLines ?? '')).contains('陰')) '$number',
        for (final (index, line) in text.lines.indexed)
          if (line.contains('陰')) '$number.${index + 1}',
      ],
    ];
    expect(yin, ['61.2']);

    expect(
      Hexagram.all.where(
        (hexagram) => [
          for (var line = 1; line <= 6; line++)
            hexagram.isYang(line) == line.isOdd,
        ].every((inPlace) => inPlace),
      ),
      [Hexagram.byNumber(63)],
    );
  });

  for (final edition in editions) {
    group(edition.id, () {
      test('is complete in each of its languages', () async {
        final folder = Directory('$_root/${edition.id}');
        expect(
          folder.listSync().map((file) => file.uri.pathSegments.last).toSet(),
          {for (final code in edition.languages) '$code.json'},
        );
        for (final code in edition.languages) {
          final file = json('${edition.id}/$code.json');
          expect(file['edition'], edition.id);
          expect(file['language'], code);
        }
        for (final language in languages) {
          final library = await Library.load(read, language, edition: edition);
          expect(library.edition!.id, edition.id);
          expect(library.renderingLanguage, edition.languageFor(language));
          expect(library.edited.keys, library.classic.keys);
          for (final number in library.classic.keys) {
            final rendering = library.renderingOf(number)!;
            expect(rendering.lines, hasLength(6), reason: '$number');
            expect(rendering.allLines != null, number <= 2, reason: '$number');
            expect(library.interpretationOf(number), isNull);
            expect(library.nameOf(number), library.edited[number]!.name);
            expect(library.nameOf(number), isNotEmpty);
            expect(library.hexagrams[number]!.questions, hasLength(3));
          }
          expect(library.editedTrigrams.keys.toSet(), {
            for (final trigram in Trigram.values) trigram.name,
          });
        }
      });

      test('calls a trigram as it calls the hexagram made of two', () async {
        final library = await Library.load(
          read,
          languages.first,
          edition: edition,
        );
        for (final trigram in Trigram.values) {
          final doubled = Hexagram.all.singleWhere(
            (hexagram) =>
                hexagram.upper == trigram && hexagram.lower == trigram,
          );
          final text = library.editedTrigrams[trigram.name]!;
          // Legge writes Khân in his table and Khan at the head of 29.
          String plain(String name) => name.replaceAll('â', 'a');
          expect(
            plain(library.nameOf(doubled.number)!),
            startsWith(plain(text.name)),
          );
          expect(text.image, isNotEmpty);
          expect(text.quality, isNotEmpty);
        }
      });

      test('the app says what it is, in every language', () {
        for (final library in libraries.values) {
          final words = library.editionWords[edition.id]!;
          expect(words.name, isNotEmpty);
          expect(words.about, contains(words.name.split(',').first));
        }
      });
    });
  }

  test('an edition that is on is released with the first language', () {
    // The stores speak of them.
    if (languages.any((l) => l.status == ContentStatus.released)) {
      for (final edition in editions.where((edition) => edition.isOn)) {
        expect(edition.status, ContentStatus.released, reason: edition.id);
      }
    }
  });

  test('at least one language is on', () {
    expect(languages.where((language) => language.isOn), isNotEmpty);
  });

  test(
    'only a section that is hidden with an edition speaks of reading it',
    () {
      for (final library in libraries.values) {
        for (final sections in library.pages.values) {
          for (final section in sections) {
            expect(
              editions.map((edition) => edition.id),
              containsAll(section.editions),
            );
            // The line compared is shown for the editions that are on.
            for (final edition in editions) {
              if (section.title == library.editionWords[edition.id]!.name) {
                expect(section.editions, [edition.id]);
              }
            }
          }
        }
      }
    },
  );

  for (final language in languages) {
    group(language.code, () {
      final library = libraries[language.code]!;
      final lexicon = Lexicon.fromJson(json('lexicon/${language.code}.json'));

      test('has the hexagrams it should, each in its file', () {
        final files = Directory('$_root/${language.code}/hexagrams')
            .listSync()
            .map((file) => file.uri.pathSegments.last);
        expect(files.toSet(), library.classic.keys.map(hexagramFile).toSet());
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

      for (final number in library.classic.keys) {
        test('hexagram $number: omens, lengths and sources', () {
          final problems = checkHexagram(
            library.hexagrams[number]!,
            library.classic[number]!,
            omens,
          );
          expect(problems, isEmpty, reason: problems.join('\n'));
        });
      }

      test('our own texts, when no edition is chosen', () {
        expect(library.edition, isNull);
        expect(library.renderingLanguage, language.code);
        for (final MapEntry(key: number, value: text)
            in library.hexagrams.entries) {
          expect(library.interpretationOf(number), text);
          final rendering = library.renderingOf(number)!;
          expect(rendering.judgement, text.judgement);
          expect(rendering.image, text.image);
          expect(rendering.lines, text.lines.map((line) => line.rendering));
          expect(rendering.allLines, text.allLines?.rendering);
        }
      });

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

      test('all that Learn teaches has a source', () {
        final learn = library.pages[ContentPage.learn]!;
        final first = libraries.values.first.pages[ContentPage.learn]!;
        expect(learn.first.part, isNotNull);
        for (final (index, section) in learn.indexed) {
          expect(checkPageBasis(section.basis, section.title), isEmpty);
          expect(section.basis, first[index].basis, reason: section.title);
          expect(section.figure, first[index].figure, reason: section.title);
          expect(section.paragraphs, hasLength(first[index].paragraphs.length));
        }
      });

      test(
        'the page on the translations has sources and quotes them',
        () async {
          final page = library.pages[ContentPage.translations]!;
          final first = libraries.values.first.pages[ContentPage.translations]!;
          for (final (index, section) in page.indexed) {
            expect(checkPageBasis(section.basis, section.title), isEmpty);
            expect(section.basis, first[index].basis, reason: section.title);
            expect(
              section.paragraphs,
              hasLength(first[index].paragraphs.length),
            );
          }
          final compared = page.map((section) => section.compared).nonNulls;
          final ComparedLine(:hexagram, :line, :words) = compared.single;
          // What the page says of the line quotes it as it stands, ours too.
          final ours = library.hexagrams[hexagram]!.lines[line - 1].rendering;
          final quoted = [
            for (final section in page)
              if (section.basis.contains('zh:$hexagram.$line'))
                for (final paragraph in section.paragraphs)
                  for (final quote in _quotation.allMatches(paragraph))
                    quote[1]!,
          ];
          expect(quoted, hasLength(3));
          for (final quote in quoted) {
            expect([...words.values, ours], contains(contains(quote)));
          }
          final editions = await Library.editions(read);
          expect(words.keys, editions.map((edition) => edition.id));
          for (final edition in editions) {
            final text = await Library.load(read, language, edition: edition);
            expect(
              words[edition.id],
              text.edited[hexagram]!.rendering.lines[line - 1],
            );
            expect(
              page.map((section) => section.title),
              contains(text.edition!.name),
            );
          }
        },
      );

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
