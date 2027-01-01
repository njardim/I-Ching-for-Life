import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';
import 'package:iching_core/iching_core.dart';
import 'package:iching_journal/iching_journal.dart';

import '../language.dart';
import '../prevailing.dart';
import '../theme.dart';
import '../widgets/ask_once.dart';
import '../widgets/controls.dart';
import '../widgets/hexagram.dart';
import '../widgets/passage.dart';
import '../widgets/rendering_text.dart';
import '../widgets/sheet.dart';
import 'hexagrams.dart';
import 'record.dart';
import 'save.dart';
import 'share.dart';

/// What a consultation gave, until the user saves it or lets it go.
///
/// While it is not saved it exists only here, in memory.
class ReadingScreen extends StatelessWidget {
  /// Shows [consultation] for [question].
  const ReadingScreen({
    required this.consultation,
    required this.question,
    super.key,
  });

  /// What the coins said, and when.
  final Consultation consultation;

  /// The question, which may be empty.
  final String question;

  Future<void> _leave(BuildContext context) async {
    final phrases = Texts.of(context).phrases;
    final answer = await askAmong(
      context,
      title: phrases(Phrase.leaveTitle),
      text: phrases(Phrase.leaveText),
      stay: phrases(Phrase.leaveNo),
      others: {
        _Leaving.save: phrases(Phrase.save),
        _Leaving.leave: phrases(Phrase.leaveYes),
      },
    );
    if (!context.mounted) return;
    switch (answer) {
      case null:
        break;
      case _Leaving.save:
        await _save(context);
      case _Leaving.leave:
        Navigator.pop(context);
    }
  }

  Future<void> _save(BuildContext context) async {
    final record = await openPage<ReadingRecord>(
      context,
      SaveScreen(consultation: consultation, question: question),
    );
    if (record == null || !context.mounted) return;
    await Navigator.pushReplacement(
      context,
      SheetRoute<void>((_) => RecordScreen(record.id, justSaved: true)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final texts = Texts.of(context);
    final phrases = texts.phrases;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_leave(context));
      },
      child: Sheet(
        title: phrases(Phrase.readingPage),
        children: [
          ReadingBody(
            consultation.reading,
            opening: [
              if (consultation.isOld)
                Text(
                  phrases(Phrase.dateOfReading, {
                    'date': phrases.date(consultation.day.asDateTime),
                  }),
                  style: ink.text(17, color: ink.soft),
                ),
              if (question.isNotEmpty) QuestionAsked(question),
            ],
          ),
          const SizedBox(height: 18),
          TextAction(
            phrases(Phrase.share),
            size: 20,
            onPressed: () => openPage<void>(
              context,
              ShareScreen(
                reading: consultation.reading,
                question: question,
                texts: texts,
              ),
            ),
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 18,
            children: [
              TextAction(
                phrases(Phrase.finish),
                size: 20,
                color: ink.soft,
                onPressed: () => unawaited(_leave(context)),
              ),
              MainAction(
                phrases(Phrase.save),
                onPressed: () => unawaited(_save(context)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _Leaving { save, leave }

/// The question of a reading, just before the answer.
class QuestionAsked extends StatelessWidget {
  /// Shows [question].
  const QuestionAsked(this.question, {super.key});

  /// The question.
  final String question;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Text(
        question,
        style: ink.text(18, color: ink.soft, italic: true, height: 1.3),
      ),
    );
  }
}

/// The hexagram, the text that prevails, and below it everything else for who
/// wants to go deeper.
class ReadingBody extends StatelessWidget {
  /// Shows [reading], with [opening] between the hexagram and the answer, and
  /// [remarks] between the answer and the rest.
  const ReadingBody(
    this.reading, {
    this.opening = const [],
    this.remarks,
    super.key,
  });

  /// What the coins said.
  final Reading reading;

  /// What is said of this reading before its answer. The hexagram stays above
  /// it, always at the same height, as on the page of the hexagram.
  final List<Widget> opening;

  /// What the user wrote about it.
  final Widget? remarks;

  /// The page of [hexagram] on top of this one, which waits as it is.
  void _open(BuildContext context, Hexagram hexagram) =>
      unawaited(openPage<void>(context, HexagramScreen(hexagram)));

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final texts = Texts.of(context);
    final phrases = texts.phrases;
    final cast = reading.cast;
    final transformed = reading.transformed;
    final changing = reading.changingLines;
    final questions = texts.hexagrams[cast.number]?.questions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HexagramHeading(
          hexagram: cast,
          lines: reading.lines,
          onOpen: () => _open(context, cast),
        ),
        const SizedBox(height: 10),
        ...opening,
        for (final passage in reading.prevailing) ...[
          _Prevailing(passage: passage, reading: reading),
          const SizedBox(height: 18),
        ],
        const EditionNote(),
        ?remarks,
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
            else ...[
              if (changing.length > 3) _PrevailsElsewhere(reading),
              for (final line in changing)
                if (reading.prevailing.contains(LineStatement(cast, line)))
                  LinePassage(cast, line, prevails: changing.length > 1)
                else
                  LinePassage(cast, line, folded: true),
            ],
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
        if (questions != null) ...[
          const SizedBox(height: 10),
          const Rule(mirrored: true),
          const SizedBox(height: 10),
          ReflectionQuestions(questions),
        ],
      ],
    );
  }
}

/// Says, among the lines that change, that none of them prevails, and what does.
class _PrevailsElsewhere extends StatelessWidget {
  const _PrevailsElsewhere(this.reading);

  final Reading reading;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final texts = Texts.of(context);
    final phrases = texts.phrases;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final passage in reading.prevailing)
            Text(
              prevailingText(passage, reading, texts).title,
              style: ink.text(18, strong: true),
            ),
          Text(
            [
              if (reading.prevailing.any((p) => p is LineStatement))
                phrases(Phrase.prevailsStill),
              phrases(Phrase.prevailsAtStart),
            ].join(' '),
            style: ink.text(18, color: ink.soft, height: 1.4),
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
    final (:title, :place, :chinese, :rendering, :essence) = prevailingText(
      passage,
      reading,
      Texts.of(context),
    );
    return PassageText(
      title: title,
      place: place,
      chinese: chinese,
      rendering: rendering,
      essence: [?essence],
      large: true,
    );
  }
}
