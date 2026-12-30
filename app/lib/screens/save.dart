import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';
import 'package:iching_journal/iching_journal.dart';

import '../app.dart';
import '../language.dart';
import '../theme.dart';
import '../widgets/ask_once.dart';
import '../widgets/controls.dart';
import '../widgets/ink_field.dart';
import '../widgets/passage.dart';
import '../widgets/sheet.dart';
import '../widgets/tags.dart';
import 'pages.dart';

/// The question, the tags and the notes of a reading, to save it or to change
/// them later. The page closes with the record that was saved.
class SaveScreen extends StatefulWidget {
  /// Saves [consultation], asked with [question].
  const SaveScreen({
    required Consultation this.consultation,
    required this.question,
    super.key,
  }) : record = null;

  /// Changes [record].
  SaveScreen.change(ReadingRecord this.record, {super.key})
    : consultation = null,
      question = record.remarks.question;

  /// What is saved, when it is new.
  final Consultation? consultation;

  /// The question so far.
  final String question;

  /// What is changed, when it was already saved.
  final ReadingRecord? record;

  @override
  State<SaveScreen> createState() => _SaveScreenState();
}

class _SaveScreenState extends State<SaveScreen> {
  late final Remarks _before =
      widget.record?.remarks ?? Remarks(question: widget.question);
  late final TextEditingController _question = TextEditingController(
    text: _before.question,
  );
  late final TextEditingController _notes = TextEditingController(
    text: _before.notes,
  );
  late Set<Tag> _tags = _before.tags;
  bool _failed = false;

  Remarks get _now => Remarks(
    question: _question.text.trim(),
    notes: _notes.text.trim(),
    tags: _tags,
  );

  @override
  void dispose() {
    _question.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _save() {
    final scope = AppScope.of(context, listen: false);
    final moment = Moment(scope.now());
    final ReadingRecord? saved;
    if (widget.record case final record?) {
      saved = scope.journal.change(record.id, _now, now: moment)
          ? record
          : null;
    } else {
      saved = scope.journal.save(
        widget.consultation!,
        _now,
        now: moment,
        contentVersion: appVersion,
        texts: Texts.of(context),
      );
    }
    if (saved != null) {
      Navigator.pop(context, saved);
    } else {
      setState(() => _failed = true);
    }
  }

  Future<void> _leave() async {
    final phrases = Texts.of(context).phrases;
    if (_now != _before &&
        !await askOnce(
          context,
          title: phrases(Phrase.leaveEditTitle),
          text: phrases(Phrase.leaveEditText),
          yes: phrases(Phrase.leaveEditYes),
          no: phrases(Phrase.leaveEditNo),
        )) {
      return;
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final texts = Texts.of(context);
    final phrases = texts.phrases;
    final consultation = widget.record?.consultation ?? widget.consultation!;
    Widget label(Phrase phrase) => Semantics(
      header: true,
      child: Text(
        phrases(phrase),
        style: ink.text(18, color: ink.soft, strong: true),
      ),
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_leave());
      },
      child: Sheet(
        children: [
          const SizedBox(height: 14),
          PageTitle(
            phrases(
              widget.record == null ? Phrase.saveTitle : Phrase.editTitle,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            nameOf(consultation.reading.cast, texts),
            style: ink.text(20, height: 1.3),
          ),
          WhenItWas(consultation),
          const SizedBox(height: 24),
          label(Phrase.question),
          InkField.question(
            controller: _question,
            hint: phrases(Phrase.askField),
            label: phrases(Phrase.question),
          ),
          const Rule(seed: 5),
          const SizedBox(height: 18),
          label(Phrase.topics),
          Text(
            phrases(Phrase.topicsHelp),
            style: ink.text(17, color: ink.soft),
          ),
          TagPicker(
            chosen: _tags,
            onChanged: (tags) => setState(() => _tags = tags),
          ),
          const SizedBox(height: 18),
          label(Phrase.notes),
          InkField(
            controller: _notes,
            hint: phrases(Phrase.notesField),
            label: phrases(Phrase.notes),
            longest: 10000,
          ),
          const Rule(seed: 9),
          const SizedBox(height: 18),
          if (_failed)
            Semantics(
              liveRegion: true,
              child: Text(phrases(Phrase.saveFailed), style: ink.text(18)),
            ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: MainAction(phrases(Phrase.save), onPressed: _save),
          ),
        ],
      ),
    );
  }
}

/// The date of a consultation, with its time and its number in the day when
/// they are known.
class WhenItWas extends StatelessWidget {
  /// When [consultation] was made.
  const WhenItWas(this.consultation, {super.key});

  /// The consultation.
  final Consultation consultation;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final phrases = Texts.of(context).phrases;
    return Text(
      [
        switch (consultation.moment) {
          final moment? => phrases.dateAndTime(moment.local),
          null => phrases(Phrase.dateOfReading, {
            'date': phrases.date(consultation.day.asDateTime),
          }),
        },
        if (consultation.number case final number?)
          phrases(Phrase.numberOfDay, {'n': number}),
      ].join('\n'),
      style: ink.text(17, color: ink.soft),
    );
  }
}
