import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';
import 'package:iching_journal/iching_journal.dart';

import '../app.dart';
import '../backup.dart';
import '../language.dart';
import '../theme.dart';
import '../widgets/controls.dart';
import '../widgets/ink_field.dart';
import '../widgets/sheet.dart';
import 'record.dart';

/// What a backup is, and the way to make one and to bring one back.
class BackupScreen extends StatefulWidget {
  /// The page.
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  /// What the last thing done here came to.
  String Function(Phrases)? _news;

  void _say(String Function(Phrases)? news) {
    if (mounted) setState(() => _news = news);
  }

  Future<void> _make() async {
    _say(null);
    final made = await Navigator.push(
      context,
      SheetRoute<bool>((_) => const MakeBackupScreen()),
    );
    if (made ?? false) _say((phrases) => phrases(Phrase.backupMade));
  }

  Future<void> _restore(Backups backups) async {
    _say(null);
    try {
      final file = await backups.pick();
      if (file == null || !mounted) return;
      final result = await Navigator.push(
        context,
        SheetRoute<({int added, int known})>((_) => RestoreScreen(file)),
      );
      if (result == null) return;
      _say(
        (phrases) => [
          phrases(Phrase.restoreAdded, {'n': result.added}),
          if (result.known > 0)
            phrases(Phrase.restoreKnown, {'n': result.known}),
        ].join('\n'),
      );
    } on Exception catch (problem) {
      _say((phrases) => phrases(problemOfRestoring(problem)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final phrases = Texts.of(context).phrases;
    final scope = AppScope.of(context);
    return Sheet(
      children: [
        const SizedBox(height: 14),
        PageTitle(phrases(Phrase.backup)),
        const SizedBox(height: 14),
        Text(phrases(Phrase.backupHelp), style: ink.text(19, height: 1.42)),
        const SizedBox(height: 10),
        Text(
          phrases(Phrase.backupCloud),
          style: ink.text(17, color: ink.soft, height: 1.4),
        ),
        const SizedBox(height: 18),
        const Rule(seed: 21),
        const SizedBox(height: 10),
        Text(
          lastBackupIn(phrases, scope.settings.lastBackup),
          style: ink.text(17, color: ink.soft),
        ),
        ListenableBuilder(
          listenable: scope.journal,
          builder: (context, _) => switch (scope.journal.records) {
            (_, final problem?) => ProblemText(problem),
            ([], _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(phrases(Phrase.backupEmpty), style: ink.text(19)),
            ),
            _ => TextAction(
              phrases(Phrase.backupMake),
              size: 22,
              onPressed: () => unawaited(_make()),
            ),
          },
        ),
        TextAction(
          phrases(Phrase.backupRestore),
          size: 22,
          onPressed: () => unawaited(
            _restore(Backups(scope.device, scope.journal, scope.settings)),
          ),
        ),
        if (_news case final news?) _News(news(phrases)),
      ],
    );
  }
}

/// The last backup in words: when it was [day], or that there is none.
String lastBackupIn(Phrases phrases, Day? day) => day == null
    ? phrases(Phrase.backupNever)
    : phrases(Phrase.backupLast, {'date': phrases.date(day.asDateTime)});

/// Why a restore failed, for the user.
Phrase problemOfRestoring(Exception problem) => switch (problem) {
  BackupException(problem: BackupProblem.newer) => Phrase.restoreNewer,
  BackupException() => Phrase.restoreNotBackup,
  _ => Phrase.restoreFailed,
};

/// Asks for a new passphrase and makes the backup. Closes with true when the
/// file is where the user wanted it.
class MakeBackupScreen extends StatefulWidget {
  /// The page.
  const MakeBackupScreen({super.key});

  @override
  State<MakeBackupScreen> createState() => _MakeBackupScreenState();
}

class _MakeBackupScreenState extends State<MakeBackupScreen> {
  final TextEditingController _first = TextEditingController();
  final TextEditingController _second = TextEditingController();
  bool _hidden = true, _busy = false;
  Phrase? _problem;

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  Future<void> _make() async {
    if (_busy) return;
    final passphrase = _first.text.trim();
    final problem = passphrase.characters.length < Backups.shortestPassphrase
        ? Phrase.passphraseShort
        : passphrase != _second.text.trim()
        ? Phrase.passphraseDiffers
        : null;
    setState(() {
      _problem = problem;
      _busy = problem == null;
    });
    if (problem != null) return;
    final scope = AppScope.of(context, listen: false);
    var made = false;
    Phrase? failure;
    try {
      made = await Backups(
        scope.device,
        scope.journal,
        scope.settings,
      ).make(passphrase, today: Day.of(scope.now()));
    } on Exception {
      failure = Phrase.backupFailed;
    }
    if (!mounted) return;
    if (made) return Navigator.pop(context, true);
    setState(() {
      _problem = failure;
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final phrases = Texts.of(context).phrases;
    return PopScope(
      // The page of the system must not open over another page.
      canPop: !_busy,
      child: Sheet(
        children: [
          const SizedBox(height: 14),
          PageTitle(phrases(Phrase.passphraseTitle), size: 36),
          const SizedBox(height: 14),
          Text(
            phrases(Phrase.passphraseHelp),
            style: ink.text(19, height: 1.42),
          ),
          const SizedBox(height: 10),
          Text(
            phrases(Phrase.passphraseWarning),
            style: ink.text(19, height: 1.42, strong: true),
          ),
          const SizedBox(height: 22),
          InkField.passphrase(
            controller: _first,
            hint: phrases(Phrase.passphrase),
            hidden: _hidden,
          ),
          const Rule(seed: 5),
          const SizedBox(height: 14),
          InkField.passphrase(
            controller: _second,
            hint: phrases(Phrase.passphraseAgain),
            hidden: _hidden,
          ),
          const Rule(seed: 9),
          SwitchLine(
            phrases(Phrase.passphraseShow),
            value: !_hidden,
            onChanged: (shown) => setState(() => _hidden = !shown),
          ),
          if (_problem case final problem?)
            _News(phrases(problem, {'n': Backups.shortestPassphrase}))
          else if (_busy)
            _News(phrases(Phrase.backupWorking)),
          const SizedBox(height: 12),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: MainAction(
              phrases(Phrase.backupCreate),
              onPressed: _busy ? null : () => unawaited(_make()),
            ),
          ),
        ],
      ),
    );
  }
}

/// Asks for the passphrase of a backup and restores it. Closes with how many
/// readings it had.
class RestoreScreen extends StatefulWidget {
  /// Restores [file].
  const RestoreScreen(this.file, {super.key});

  /// The backup, still encrypted.
  final Uint8List file;

  @override
  State<RestoreScreen> createState() => _RestoreScreenState();
}

class _RestoreScreenState extends State<RestoreScreen> {
  final TextEditingController _passphrase = TextEditingController();
  bool _hidden = true, _busy = false;
  Phrase? _problem;

  @override
  void dispose() {
    _passphrase.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    if (_busy) return;
    setState(() {
      _problem = null;
      _busy = true;
    });
    final scope = AppScope.of(context, listen: false);
    Phrase problem;
    try {
      final result = await Backups(
        scope.device,
        scope.journal,
        scope.settings,
      ).restore(widget.file, _passphrase.text);
      if (!mounted) return;
      if (result != null) return Navigator.pop(context, result);
      problem = Phrase.restoreWrong;
    } on Exception catch (failure) {
      problem = problemOfRestoring(failure);
    }
    if (!mounted) return;
    setState(() {
      _problem = problem;
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final phrases = Texts.of(context).phrases;
    return PopScope(
      canPop: !_busy,
      child: Sheet(
        children: [
          const SizedBox(height: 14),
          PageTitle(phrases(Phrase.restoreTitle), size: 36),
          const SizedBox(height: 14),
          Text(phrases(Phrase.restoreHelp), style: ink.text(19, height: 1.42)),
          const SizedBox(height: 22),
          InkField.passphrase(
            controller: _passphrase,
            hint: phrases(Phrase.passphrase),
            hidden: _hidden,
          ),
          const Rule(seed: 5),
          SwitchLine(
            phrases(Phrase.passphraseShow),
            value: !_hidden,
            onChanged: (shown) => setState(() => _hidden = !shown),
          ),
          if (_problem case final problem?)
            _News(phrases(problem))
          else if (_busy)
            _News(phrases(Phrase.restoreWorking)),
          const SizedBox(height: 12),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: ListenableBuilder(
              listenable: _passphrase,
              builder: (context, _) => MainAction(
                phrases(Phrase.restoreYes),
                onPressed: _busy || _passphrase.text.trim().isEmpty
                    ? null
                    : () => unawaited(_restore()),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// What happened, which a screen reader says at once.
class _News extends StatelessWidget {
  const _News(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(text, style: Ink.of(context).text(19, height: 1.35)),
    ),
  );
}
