import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';

import '../app.dart';
import '../device.dart';
import '../language.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets/controls.dart';
import '../widgets/sheet.dart';
import 'pages.dart';

/// What the user can change.
class SettingsScreen extends StatelessWidget {
  /// The page.
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final texts = Texts.of(context);
    final phrases = texts.phrases;
    final scope = AppScope.of(context);
    final settings = scope.settings;
    final editions = [
      for (final edition in scope.editions) texts.editionWords[edition.id]!,
    ];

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
        if (editions.isNotEmpty) ...[
          choices(
            Phrase.hexagramText,
            {
              null: phrases(Phrase.ourText),
              for (final edition in editions) edition.id: edition.name,
            },
            chooseEdition(scope.editions, settings.edition)?.id,
            (id) => settings.edition = id,
          ),
          for (final edition in editions)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                edition.about,
                style: ink.text(16.5, color: ink.soft, height: 1.35),
              ),
            ),
          const TranslationsLink(),
          const SizedBox(height: 12),
        ],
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
        const SizedBox(height: 10),
        choices(
          Phrase.textSize,
          {
            TextSize.normal: phrases(Phrase.textNormal),
            TextSize.large: phrases(Phrase.textLarge),
          },
          settings.textSize,
          (size) => settings.textSize = size,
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
        if (_noCode) News(phrases(Phrase.lockNoCode)),
      ],
    );
  }
}
