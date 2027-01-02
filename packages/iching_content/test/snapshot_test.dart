import 'dart:io';

import 'package:iching_content/iching_content.dart';
import 'package:test/test.dart';

/// The texts that the journal keeps beside a reading.
Future<void> main() async {
  Future<String> read(String path) =>
      File('../../content/$path').readAsString();
  final [portuguese, english] = [
    for (final language in await Library.languages(read))
      await Library.load(read, language),
  ];

  test('gives back the same texts, and nothing about the others', () {
    final snapshot = portuguese.snapshot(
      hexagrams: {60, 11},
      trigrams: {'water', 'lake'},
    );
    expect(snapshot.keys, [
      ...['classic/60', 'hexagram/60', 'classic/11', 'hexagram/11'],
      ...['trigram/water', 'trigram/lake'],
    ]);
    final then = portuguese.withSnapshot(snapshot);
    expect(then.hexagrams.keys, [60, 11]);
    expect(then.classic.keys, [60, 11]);
    expect(then.trigrams.keys, ['water', 'lake']);
    final (old, now) = (then.hexagrams[60]!, portuguese.hexagrams[60]!);
    expect(old.name, now.name);
    expect(old.lines[2].rendering, now.lines[2].rendering);
    expect(old.lines[2].essence.text, now.lines[2].essence.text);
    expect(old.reading.map((p) => p.text), now.reading.map((p) => p.text));
    expect(old.questions, now.questions);
    expect(then.classic[60]!.lines, portuguese.classic[60]!.lines);
    expect(then.trigrams['water']!.lower, portuguese.trigrams['water']!.lower);
    // Taken again, it is the same to the letter: the journal compares them.
    expect(
      then.snapshot(hexagrams: {60, 11}, trigrams: {'water', 'lake'}),
      snapshot,
    );
  });

  test('keeps the notes on the sources with their hexagram', () {
    final snapshot = portuguese.snapshot(hexagrams: {49}, trigrams: {});
    expect(snapshot.keys, ['classic/49', 'hexagram/49', 'notes/49']);
    final then = portuguese.withSnapshot(snapshot);
    expect(then.hexagrams.keys, [49]);
    expect(then.sourceNotes, {
      for (final place in ['49.judgement', '49.2'])
        place: portuguese.sourceNotes[place],
    });
  });

  test('keeps the edition that was read, and ours without it', () async {
    final [edition, ...] = await Library.editions(read);
    final [language, _] = await Library.languages(read);
    final legge = await Library.load(read, language, edition: edition);
    final snapshot = legge.snapshot(hexagrams: {1}, trigrams: {'heaven'});
    expect(snapshot.keys, [
      ...['classic/1', 'hexagram/1', 'legge/1'],
      ...['trigram/heaven', 'legge-trigram/heaven'],
    ]);
    // Whoever opens it later may be reading ours, or the same edition.
    for (final library in [portuguese, legge]) {
      final then = library.withSnapshot(snapshot);
      expect(then.edition!.name, 'James Legge, 1882');
      expect(then.renderingLanguage, 'en-GB');
      expect(
        then.renderingOf(1)!.allLines,
        contains('the use of the number nine'),
      );
      expect(then.interpretationOf(1), isNull);
      expect(then.nameOf(1), '_Kh_ien');
      expect(then.editedTrigrams['heaven']!.image, 'Heaven, the sky.');
      expect(then.snapshot(hexagrams: {1}, trigrams: {'heaven'}), snapshot);
    }
    final ours = portuguese.snapshot(hexagrams: {1}, trigrams: {'heaven'});
    expect(ours.keys, isNot(contains('legge/1')));
    final then = legge.withSnapshot(ours);
    expect(then.edition, isNull);
    expect(then.renderingOf(1)!.judgement, portuguese.hexagrams[1]!.judgement);
    expect(then.renderingLanguage, 'pt-PT');
    expect(then.nameOf(1), portuguese.hexagrams[1]!.name);
    expect(then.editedTrigrams, isEmpty);
  });

  test('keeps each edition under its own name', () async {
    final [_, wilhelm] = await Library.editions(read);
    final [language, _] = await Library.languages(read);
    final german = await Library.load(read, language, edition: wilhelm);
    final snapshot = german.snapshot(hexagrams: {2}, trigrams: {'earth'});
    expect(snapshot.keys, contains('wilhelm/2'));
    final then = portuguese.withSnapshot(snapshot);
    expect(then.edition!.name, 'Richard Wilhelm, 1924');
    expect(then.renderingLanguage, 'de-DE');
    expect(then.renderingOf(2)!.allLines, startsWith('Wenn lauter Sechsen'));
  });

  test('speaks the language it was taken in', () {
    final snapshot = english.snapshot(hexagrams: {60}, trigrams: {});
    expect(
      english.withSnapshot(snapshot).hexagrams[60]!.name,
      english.hexagrams[60]!.name,
    );
    expect(snapshot, isNot(portuguese.snapshot(hexagrams: {60}, trigrams: {})));
  });
}
