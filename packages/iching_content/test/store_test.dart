import 'dart:convert';
import 'dart:io';

import 'package:iching_content/iching_content.dart';
import 'package:iching_content/validation.dart';
import 'package:test/test.dart';

const _root = '../../store';

/// The longest text that both stores take, in characters. The keywords are for
/// Apple only, which counts them in bytes: they have their own test.
const _longest = {
  'name': 30,
  'subtitle': 30,
  'short-description': 80,
  'promotional-text': 170,
  'description': 4000,
  'captions': 300,
  'keywords': 100,
};

void main() {
  final languages = [
    for (final language in jsonDecode(
      File('../../content/languages.json').readAsStringSync(),
    ) as List)
      (language as Json)['code']! as String,
  ];
  String read(String language, String name) {
    final text = File('$_root/$language/$name.txt').readAsStringSync();
    expect(text, endsWith('\n'), reason: name);
    return text.substring(0, text.length - 1);
  }

  for (final language in languages) {
    group('the page in the stores, $language', () {
      test('has every text, and none is too long', () {
        expect(
          Directory('$_root/$language').listSync().map((f) {
            return f.uri.pathSegments.last;
          }).toSet(),
          {for (final name in _longest.keys) '$name.txt', 'pages.json'},
        );
        for (final MapEntry(key: name, value: most) in _longest.entries) {
          final text = read(language, name);
          expect(text, isNotEmpty, reason: name);
          expect(text.runes.length, lessThanOrEqualTo(most), reason: name);
        }
      });

      test('has no forbidden word and no careless typing', () {
        final lexicon = Lexicon.fromJson(
          jsonDecode(
            File('../../content/lexicon/$language.json').readAsStringSync(),
          ) as Json,
        );
        final problems = checkWording(
          {
            for (final name in _longest.keys) name: read(language, name),
            'pages': jsonDecode(
              File('$_root/$language/pages.json').readAsStringSync(),
            ) as Json,
          },
          lexicon,
          language,
        );
        expect(problems, isEmpty, reason: problems.join('\n'));
      });

      test('says in its first line what the app is', () {
        // Section 11 of the specification, for guideline 4.3(b) of Apple.
        for (final name in ['subtitle', 'short-description']) {
          expect(read(language, name), contains(RegExp('sabedoria|wisdom')));
        }
        for (final name in ['description', 'captions']) {
          expect(
            read(language, name).split('\n').first,
            contains(RegExp('livro de sabedoria|book of wisdom')),
          );
        }
      });

      test('has keywords that Apple takes and does not know already', () {
        final keywords = read(language, 'keywords');
        expect(utf8.encode(keywords).length, lessThanOrEqualTo(100));
        final words = keywords.split(',');
        expect(words.toSet(), hasLength(words.length));
        // Apple searches the name and the subtitle as well.
        final known = '${read(language, 'name')} ${read(language, 'subtitle')}'
            .toLowerCase()
            .split(' ');
        for (final word in words) {
          expect(word, matches(RegExp(r'^\S+$')));
          expect(known, isNot(contains(word)));
        }
      });
    });
  }

  test('the notes for Apple fit in their field', () {
    final page = File('../../docs/app-review-notes.md').readAsStringSync();
    final notes = RegExp(r'```text\n([^`]+)\n```').firstMatch(page)![1]!;
    expect(notes, contains('4.3(b)'));
    expect(utf8.encode(notes).length, lessThanOrEqualTo(4000));
  });

  test('the front page on GitHub says what the stores say', () {
    final page = File('../../README.md').readAsStringSync();
    for (final name in ['subtitle', 'short-description', 'description']) {
      for (final line in read('en-GB', name).split('\n')) {
        expect(page, contains(line.replaceFirst('• ', '- ')), reason: name);
      }
    }
    for (final (index, caption) in read(
      'en-GB',
      'captions',
    ).split('\n').indexed) {
      expect(
        page,
        contains('front-page/${index + 1}.png" width="32%" alt="$caption"'),
      );
    }
    final pictures = RegExp(r'docs/front-page/\w+\.png').allMatches(page);
    expect(pictures, hasLength(8));
    for (final picture in pictures) {
      expect(File('../../${picture[0]}').existsSync(), isTrue);
    }
  });

  test('only the translations that are on are named', () async {
    final editions = await Library.editions(
      (path) => File('../../content/$path').readAsString(),
    );
    final texts = {
      for (final language in languages)
        'store/$language/description.txt': read(language, 'description'),
      'README.md': File('../../README.md').readAsStringSync(),
      'docs/app-review-notes.md': RegExp(r'```text\n([^`]+)\n```').firstMatch(
        File('../../docs/app-review-notes.md').readAsStringSync(),
      )![1]!,
    };
    for (final edition in editions) {
      final name = RegExp('\\b${edition.id}\\b', caseSensitive: false);
      for (final MapEntry(key: file, value: text) in texts.entries) {
        expect(
          name.hasMatch(text),
          edition.isOn,
          reason: '$file, and "on" of ${edition.id} in content/editions.json',
        );
      }
    }
  });

  test('there are as many captions in every language', () {
    expect({
      for (final language in languages)
        read(language, 'captions').split('\n').length,
    }, hasLength(1));
  });
}
