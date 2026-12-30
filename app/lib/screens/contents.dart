import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';

import '../language.dart';
import '../theme.dart';
import '../widgets/controls.dart';
import '../widgets/sheet.dart';
import 'hexagrams.dart';
import 'journal.dart';
import 'pages.dart';
import 'settings.dart';

/// The other pages of the app.
class ContentsScreen extends StatelessWidget {
  /// The contents.
  const ContentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final phrases = Texts.of(context).phrases;
    Widget entry(Phrase phrase, WidgetBuilder page) => Press(
      onPressed: () => Navigator.push(context, SheetRoute<void>(page)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Expanded(
              child: Text(phrases(phrase), style: ink.text(26, height: 1.2)),
            ),
            ExcludeSemantics(child: InkArrow(color: ink.soft)),
          ],
        ),
      ),
    );
    return Sheet(
      children: [
        const SizedBox(height: 14),
        PageTitle(phrases(Phrase.contents)),
        const SizedBox(height: 26),
        entry(Phrase.journal, (_) => const JournalScreen()),
        entry(Phrase.allHexagrams, (_) => const HexagramsScreen()),
        entry(
          Phrase.learn,
          (_) => const TextScreen(ContentPage.learn, Phrase.learn),
        ),
        entry(Phrase.settings, (_) => const SettingsScreen()),
        entry(Phrase.about, (_) => const AboutScreen()),
      ],
    );
  }
}
