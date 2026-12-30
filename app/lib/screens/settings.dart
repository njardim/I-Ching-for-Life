import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';

import '../app.dart';
import '../device.dart';
import '../language.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets/ask_once.dart';
import '../widgets/controls.dart';
import '../widgets/sheet.dart';
import 'backup.dart';

/// What the user can change.
class SettingsScreen extends StatelessWidget {
  /// The page.
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final phrases = Texts.of(context).phrases;
    final scope = AppScope.of(context);
    final settings = scope.settings;

    Widget choices<T>(
      Phrase title,
      Map<T, String> options,
      T chosen,
      void Function(T) choose,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(phrases(title), style: ink.text(20, height: 1.25)),
        Choices(options: options, chosen: chosen, onChosen: choose),
      ],
    );

    return Sheet(
      children: [
        const SizedBox(height: 14),
        PageTitle(phrases(Phrase.settings)),
        const SizedBox(height: 22),
        choices(
          Phrase.language,
          {
            null: phrases(Phrase.followSystem),
            for (final language in scope.languages)
              language.code: language.name,
          },
          settings.language,
          (code) => settings.language = code,
        ),
        const SizedBox(height: 10),
        choices(
          Phrase.theme,
          {
            PaperChoice.day: phrases(Phrase.themeDay),
            PaperChoice.night: phrases(Phrase.themeNight),
            PaperChoice.system: phrases(Phrase.followSystem),
          },
          settings.paper,
          (paper) => settings.paper = paper,
        ),
        const SizedBox(height: 8),
        const Rule(seed: 12),
        const SizedBox(height: 4),
        SwitchLine(
          phrases(Phrase.sound),
          value: settings.sound,
          onChanged: (value) => settings.sound = value,
        ),
        SwitchLine(
          phrases(Phrase.touch),
          value: settings.touch,
          onChanged: (value) => settings.touch = value,
        ),
        SwitchLine(
          phrases(Phrase.shake),
          value: settings.shake,
          onChanged: (value) => settings.shake = value,
        ),
        SwitchLine(
          phrases(Phrase.faster),
          value: settings.faster,
          onChanged: (value) => settings.faster = value,
        ),
        SwitchLine(
          phrases(Phrase.sourceNotes),
          help: phrases(Phrase.sourceNotesHelp),
          value: settings.sourceNotes,
          onChanged: (value) => settings.sourceNotes = value,
        ),
        const SizedBox(height: 8),
        const Rule(seed: 15),
        const SizedBox(height: 4),
        const _LockLine(),
        const _BackupLine(),
        const SizedBox(height: 8),
        const Rule(seed: 18),
        const SizedBox(height: 4),
        const _EraseLine(),
      ],
    );
  }
}

/// Turns the lock on or off, once the owner of the phone is there.
class _LockLine extends StatefulWidget {
  const _LockLine();

  @override
  State<_LockLine> createState() => _LockLineState();
}

class _LockLineState extends State<_LockLine> {
  bool _noCode = false;

  Future<void> _turn(AppScope scope, {required bool on}) async {
    final owner = await scope.lock.turn(on: on);
    if (mounted) setState(() => _noCode = on && owner == Owner.noCode);
  }

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final phrases = Texts.of(context).phrases;
    final scope = AppScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchLine(
          phrases(Phrase.lock),
          help: phrases(Phrase.lockHelp),
          value: scope.settings.lock,
          onChanged: (on) => unawaited(_turn(scope, on: on)),
        ),
        if (_noCode)
          Semantics(
            liveRegion: true,
            child: Text(phrases(Phrase.lockNoCode), style: ink.text(18)),
          ),
      ],
    );
  }
}

/// Opens the page of the backup, and says when the last one was.
class _BackupLine extends StatelessWidget {
  const _BackupLine();

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final phrases = Texts.of(context).phrases;
    return Press(
      alignment: AlignmentDirectional.centerStart,
      onPressed: () => unawaited(
        Navigator.push(context, SheetRoute<void>((_) => const BackupScreen())),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    phrases(Phrase.backup),
                    style: ink.text(20, height: 1.25),
                  ),
                  Text(
                    lastBackupIn(
                      phrases,
                      AppScope.of(context).settings.lastBackup,
                    ),
                    style: ink.text(16, color: ink.soft, height: 1.3),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 18),
            ExcludeSemantics(child: InkArrow(color: ink.soft)),
          ],
        ),
      ),
    );
  }
}

/// Deletes all that the app keeps on the phone, and starts again.
class _EraseLine extends StatefulWidget {
  const _EraseLine();

  @override
  State<_EraseLine> createState() => _EraseLineState();
}

class _EraseLineState extends State<_EraseLine> {
  bool _failed = false;

  Future<void> _erase(AppScope scope, Phrases phrases) async {
    if (!await askOnce(
      context,
      title: phrases(Phrase.eraseTitle),
      text: phrases(Phrase.eraseText),
      yes: phrases(Phrase.erase),
      no: phrases(Phrase.deleteNo),
    )) {
      return;
    }
    // The settings only after the readings: if those stay, so does the lock.
    if (!scope.journal.deleteAll()) {
      if (mounted) setState(() => _failed = true);
      return;
    }
    await scope.settings.forget();
    if (mounted) Navigator.popUntil(context, (page) => page.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final phrases = Texts.of(context).phrases;
    final scope = AppScope.of(context, listen: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextAction(
          phrases(Phrase.erase),
          size: 20,
          color: ink.soft,
          onPressed: () => unawaited(_erase(scope, phrases)),
        ),
        if (_failed)
          Semantics(
            liveRegion: true,
            child: Text(phrases(Phrase.eraseFailed), style: ink.text(18)),
          ),
      ],
    );
  }
}
