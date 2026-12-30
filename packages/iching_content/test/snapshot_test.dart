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
    // 49 has no translation yet, and says so then as now.
    expect(snapshot.keys, ['classic/49', 'notes/49']);
    final then = portuguese.withSnapshot(snapshot);
    expect(then.hexagrams, isEmpty);
    expect(then.sourceNotes, {
      for (final place in ['49.judgement', '49.2'])
        place: portuguese.sourceNotes[place],
    });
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
