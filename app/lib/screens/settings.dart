import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';

import '../app.dart';
import '../language.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets/controls.dart';
import '../widgets/sheet.dart';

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
        Wrap(
          spacing: 22,
          children: [
            for (final MapEntry(key: value, value: label) in options.entries)
              TextAction(
                label,
                size: 19,
                selected: value == chosen,
                strong: value == chosen,
                color: value == chosen ? ink.green : ink.soft,
                onPressed: () => choose(value),
              ),
          ],
        ),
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
      ],
    );
  }
}
