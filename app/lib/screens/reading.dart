import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';
import 'package:iching_core/iching_core.dart';

import '../language.dart';
import '../theme.dart';
import '../widgets/ask_once.dart';
import '../widgets/controls.dart';
import '../widgets/hexagram.dart';
import '../widgets/passage.dart';
import '../widgets/sheet.dart';
import 'hexagrams.dart';

/// The answer: first the text that prevails, and below it everything else for
/// who wants to go deeper.
///
/// It exists only while this page is open. Nothing is written on the phone.
class ReadingScreen extends StatelessWidget {
  /// Shows [reading] for [question], made on [oldDay] if it is an old one.
  const ReadingScreen({
    required this.reading,
    required this.question,
    this.oldDay,
    super.key,
  });

  /// What the coins said.
  final Reading reading;

  /// The question, which may be empty.
  final String question;

  /// The day the user gave to an old reading.
  final DateTime? oldDay;

  Future<void> _leave(BuildContext context) async {
    final phrases = Texts.of(context).phrases;
    final leave = await askOnce(
      context,
      title: phrases(Phrase.leaveTitle),
      text: phrases(Phrase.leaveText),
      yes: phrases(Phrase.leaveYes),
      no: phrases(Phrase.leaveNo),
    );
    if (leave && context.mounted) Navigator.pop(context);
  }

  /// The page of [hexagram] on top of this one, which waits as it is.
  void _open(BuildContext context, Hexagram hexagram) => unawaited(
    Navigator.push(context, SheetRoute<void>((_) => HexagramScreen(hexagram))),
  );

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final texts = Texts.of(context);
    final phrases = texts.phrases;
    final cast = reading.cast;
    final transformed = reading.transformed;
    final changing = reading.changingLines;
    final questions = texts.hexagrams[cast.number]?.questions;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_leave(context));
      },
      child: Sheet(
        children: [
          if (oldDay case final day?)
            Text(
              phrases(Phrase.dateOfReading, {'date': phrases.date(day)}),
              style: ink.text(17, color: ink.soft),
            ),
          if (question.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Text(
                question,
                style: ink.text(18, color: ink.soft, italic: true, height: 1.3),
              ),
            ),
          HexagramHeading(
            hexagram: cast,
            lines: reading.lines,
            onOpen: () => _open(context, cast),
          ),
          const SizedBox(height: 24),
          for (final passage in reading.prevailing) ...[
            _Prevailing(passage: passage, reading: reading),
            const SizedBox(height: 18),
          ],
          const Rule(),
          const SizedBox(height: 10),
          FoldingSection(
            title: phrases(Phrase.castHexagram),
            summary: nameOf(cast, texts),
            children: [HexagramBody(cast)],
          ),
          FoldingSection(
            title: phrases(Phrase.changingLines),
            summary: changing.isEmpty ? '' : phrases.list(changing),
            children: [
              if (changing.isEmpty)
                Text(phrases(Phrase.stable), style: ink.text(18.5))
              else
                for (final line in changing) LinePassage(cast, line),
              if (reading.prevailing.any((p) => p is AllLinesStatement))
                LinePassage(cast, null),
            ],
          ),
          FoldingSection(
            title: phrases(Phrase.transformedHexagram),
            summary: reading.isStable ? '' : nameOf(transformed, texts),
            children: [
              if (reading.isStable)
                Text(phrases(Phrase.stable), style: ink.text(18.5))
              else ...[
                HexagramHeading(
                  hexagram: transformed,
                  lines: stableLines(transformed),
                  small: true,
                  onOpen: () => _open(context, transformed),
                ),
                const SizedBox(height: 16),
                HexagramBody(transformed),
              ],
            ],
          ),
          FoldingSection(
            title: phrases(Phrase.trigrams),
            children: [TrigramPair(cast)],
          ),
          const SizedBox(height: 10),
          if (questions != null) ReflectionQuestions(questions),
          const SizedBox(height: 18),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: MainAction(
              phrases(Phrase.finish),
              onPressed: () => unawaited(_leave(context)),
            ),
          ),
        ],
      ),
    );
  }
}

/// The text to read first, with its essence: a complete answer by itself.
class _Prevailing extends StatelessWidget {
  const _Prevailing({required this.passage, required this.reading});

  final Passage passage;
  final Reading reading;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final phrases = texts.phrases;
    final hexagram = passage.hexagram;
    final text = texts.hexagrams[hexagram.number];
    final classic = texts.classic[hexagram.number]!;
    final (title, unit, chinese, rendering, essence) = switch (passage) {
      Judgement() => (
        hexagram == reading.cast
            ? phrases(Phrase.prevailsJudgement)
            : phrases(Phrase.prevailsTransformed, {
                'n': hexagram.number,
                'name': text?.name ?? hexagram.pinyin,
              }),
        'judgement',
        classic.judgement,
        text?.judgement,
        text?.essence,
      ),
      LineStatement(:final line) => (
        phrases(Phrase.prevailsLine, {'n': line}),
        '$line',
        classic.lines[line - 1],
        text?.lines[line - 1].rendering,
        text?.lines[line - 1].essence,
      ),
      AllLinesStatement() => (
        phrases(Phrase.prevailsAllLines),
        'all',
        classic.allLines!,
        text?.allLines?.rendering,
        text?.allLines?.essence,
      ),
    };
    return PassageText(
      title: title,
      place: '${hexagram.number}.$unit',
      chinese: chinese,
      rendering: rendering,
      essence: [?essence?.text],
      large: true,
    );
  }
}
