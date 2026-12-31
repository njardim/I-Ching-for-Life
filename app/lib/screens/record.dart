import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';
import 'package:iching_journal/iching_journal.dart';

import '../app.dart';
import '../journal.dart';
import '../language.dart';
import '../theme.dart';
import '../widgets/ask_once.dart';
import '../widgets/controls.dart';
import '../widgets/sheet.dart';
import '../widgets/tags.dart';
import 'backup.dart';
import 'reading.dart';
import 'save.dart';
import 'share.dart';

/// A saved reading.
///
/// It is shown in the language and with the texts of today. When those that the
/// user read then were others, they are one tap away.
class RecordScreen extends StatefulWidget {
  /// Shows the reading [id], and says so when it was [justSaved].
  const RecordScreen(this.id, {this.justSaved = false, super.key});

  /// Its identifier in the journal.
  final String id;

  /// Whether the user comes from saving it.
  final bool justSaved;

  @override
  State<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends State<RecordScreen> {
  late final JournalBook _journal = AppScope.of(context, listen: false).journal;

  /// The texts that were shown then.
  late final Map<String, String> _shownThen =
      _journal.textsOf(widget.id) ?? const {};

  /// The same texts as a library, while the user reads them.
  Library? _then;

  /// What is on the page. It stays there while the page of a deleted reading
  /// closes.
  ReadingRecord? _record;

  bool _failed = false;

  /// Whether to say what losing the phone means: once, when the user has just
  /// saved the fifth reading and has no backup.
  late final bool _explains;

  static const int _worthABackup = 5;

  @override
  void initState() {
    super.initState();
    final settings = AppScope.of(context, listen: false).settings;
    _explains =
        widget.justSaved &&
        !settings.backupExplained &&
        settings.lastBackup == null &&
        _journal.records.$1.length >= _worthABackup;
    if (_explains) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => settings.backupExplained = true,
      );
    }
  }

  Future<void> _showThen(ReadingRecord record) async {
    final scope = AppScope.of(context, listen: false);
    // The words around the texts must speak the same language as the texts.
    final language = scope.languages
        .where((language) => language.code == record.language)
        .firstOrNull;
    final library = language == null
        ? Texts.of(context)
        : await scope.loadTexts(language);
    if (mounted) setState(() => _then = library.withSnapshot(_shownThen));
  }

  Future<void> _delete() async {
    final phrases = Texts.of(context).phrases;
    final sure = await askOnce(
      context,
      title: phrases(Phrase.deleteTitle),
      text: phrases(Phrase.deleteText),
      yes: phrases(Phrase.delete),
      no: phrases(Phrase.deleteNo),
    );
    if (!sure || !mounted) return;
    if (_journal.delete(widget.id)) {
      Navigator.pop(context);
    } else {
      setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _journal,
    builder: (context, _) {
      final (records, problem) = _journal.records;
      final record = _record =
          records.where((record) => record.id == widget.id).firstOrNull ??
          _record;
      return Sheet(
        title: Texts.of(context).phrases(Phrase.readingPage),
        children: [
          if (record != null)
            ..._content(context, record)
          else if (problem != null)
            ProblemText(problem),
        ],
      );
    },
  );

  List<Widget> _content(BuildContext context, ReadingRecord record) {
    final ink = Ink.of(context);
    final texts = Texts.of(context);
    final phrases = texts.phrases;
    final ReadingRecord(:consultation, :remarks) = record;
    final reading = consultation.reading;
    final then = _then;
    final changed =
        _shownThen.isNotEmpty &&
        (record.language != texts.language.code ||
            !mapEquals(_shownThen, textsOfReading(reading, texts)));
    final opening = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.justSaved)
          Semantics(
            liveRegion: true,
            child: Text(
              phrases(Phrase.saved),
              style: ink.text(17, color: ink.green, strong: true),
            ),
          ),
        if (_explains) const _AboutBackup(),
        WhenItWas(consultation),
        if (remarks.tags.isNotEmpty)
          Text(
            namesOfTags(remarks.tags, phrases),
            style: ink.text(17, color: ink.green),
          ),
        const SizedBox(height: 14),
        if (remarks.question.isNotEmpty) QuestionAsked(remarks.question),
        if (then != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(
              phrases(Phrase.textThenNote),
              style: ink.text(17, color: ink.green),
            ),
          ),
      ],
    );
    return [
      Texts(
        library: then ?? texts,
        child: ReadingBody(
          reading,
          opening: [Texts(library: texts, child: opening)],
          remarks: remarks.notes.isEmpty
              ? null
              // The user's own words stay among the words of today.
              : Texts(library: texts, child: _Notes(remarks.notes)),
        ),
      ),
      const SizedBox(height: 18),
      const Rule(seed: 9),
      TextAction(
        phrases(Phrase.share),
        onPressed: () => Navigator.push(
          context,
          SheetRoute<void>(
            (_) => ShareScreen(
              reading: reading,
              question: remarks.question,
              // What the user sees is what is shared.
              texts: then ?? texts,
            ),
          ),
        ),
      ),
      TextAction(
        phrases(Phrase.edit),
        onPressed: () => Navigator.push(
          context,
          SheetRoute<ReadingRecord>((_) => SaveScreen.change(record)),
        ),
      ),
      if (then != null)
        TextAction(
          phrases(Phrase.textNow),
          onPressed: () => setState(() => _then = null),
        )
      else if (changed)
        TextAction(
          phrases(Phrase.textThen),
          onPressed: () => unawaited(_showThen(record)),
        ),
      TextAction(
        phrases(Phrase.delete),
        color: ink.soft,
        onPressed: () => unawaited(_delete()),
      ),
      if (_failed) const ProblemText(JournalProblem.closed),
    ];
  }
}

/// Says once what losing the phone without a backup means.
class _AboutBackup extends StatelessWidget {
  const _AboutBackup();

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final phrases = Texts.of(context).phrases;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(phrases(Phrase.backupNotice), style: ink.text(18, height: 1.4)),
          TextAction(
            phrases(Phrase.backup),
            onPressed: () => Navigator.push(
              context,
              SheetRoute<void>((_) => const BackupScreen()),
            ),
          ),
          const Rule(seed: 24),
        ],
      ),
    );
  }
}

class _Notes extends StatelessWidget {
  const _Notes(this.notes);

  final String notes;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              Texts.of(context).phrases(Phrase.notes),
              style: ink.text(18, color: ink.soft, strong: true),
            ),
          ),
          const SizedBox(height: 4),
          Text(notes, style: ink.text(18.5, height: 1.45)),
        ],
      ),
    );
  }
}

/// Says why the journal cannot be shown.
class ProblemText extends StatelessWidget {
  /// Says [problem].
  const ProblemText(this.problem, {super.key});

  /// What happened.
  final JournalProblem problem;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      Texts.of(context).phrases(switch (problem) {
        JournalProblem.closed => Phrase.journalClosed,
        JournalProblem.newer => Phrase.journalNewer,
      }),
      style: Ink.of(context).text(19),
    ),
  );
}
