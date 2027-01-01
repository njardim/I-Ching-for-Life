import 'package:iching_content/iching_content.dart';
import 'package:iching_core/iching_core.dart';

/// The words of a text that prevails in a reading.
typedef PrevailingText = ({
  /// What it is: "Line 3 prevails".
  String title,

  /// Its place, such as `60.3`.
  String place,

  /// The original.
  String chinese,

  /// What the original says, or null while it is not written.
  String? rendering,

  /// Its interpretation, or null when the user reads another edition.
  String? essence,
});

/// The words of [passage], which prevails in [reading], from [texts].
PrevailingText prevailingText(Passage passage, Reading reading, Library texts) {
  final phrases = texts.phrases;
  final hexagram = passage.hexagram;
  final rendering = texts.renderingOf(hexagram.number);
  final text = texts.interpretationOf(hexagram.number);
  final classic = texts.classic[hexagram.number]!;
  final n = hexagram.number;
  return switch (passage) {
    Judgement() => (
      title: hexagram == reading.cast
          ? phrases(Phrase.prevailsJudgement)
          : phrases(Phrase.prevailsTransformed, {
              'n': n,
              'name': texts.hexagrams[n]?.name ?? hexagram.pinyin,
            }),
      place: '$n.judgement',
      chinese: classic.judgement,
      rendering: rendering?.judgement,
      essence: text?.essence.text,
    ),
    LineStatement(:final line) => (
      title: phrases(Phrase.prevailsLine, {'n': line}),
      place: '$n.$line',
      chinese: classic.lines[line - 1],
      rendering: rendering?.lines[line - 1],
      essence: text?.lines[line - 1].essence.text,
    ),
    AllLinesStatement() => (
      title: phrases(Phrase.prevailsAllLines),
      place: '$n.all',
      chinese: classic.allLines!,
      rendering: rendering?.allLines,
      essence: text?.allLines?.essence.text,
    ),
  };
}
