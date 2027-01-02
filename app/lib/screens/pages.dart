import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';

import '../app.dart';
import '../app_name.dart';
import '../language.dart';
import '../preview.dart';
import '../theme.dart';
import '../widgets/controls.dart';
import '../widgets/figures.dart';
import '../widgets/passage.dart';
import '../widgets/sheet.dart';

/// A page made of titles and paragraphs.
class TextScreen extends StatelessWidget {
  /// Shows [page] under the title [title].
  const TextScreen(this.page, this.title, {super.key});

  /// Which page.
  final ContentPage page;

  /// Its title.
  final Phrase title;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    return Sheet(
      children: [
        const SizedBox(height: 14),
        PageTitle(texts.phrases(title)),
        ..._sections(context, texts.pages[page]!),
        if (page == ContentPage.learn) ...[
          const SizedBox(height: 14),
          const TranslationsLink(),
        ],
      ],
    );
  }
}

/// Opens the page that compares the translations, where there is one to choose.
class TranslationsLink extends StatelessWidget {
  /// The words that open it.
  const TranslationsLink({super.key});

  @override
  Widget build(BuildContext context) => AppScope.of(context).editions.isEmpty
      ? const SizedBox.shrink()
      : TextAction(
          Texts.of(context).phrases(Phrase.compareTranslations),
          onPressed: () => openPage<void>(
            context,
            const TextScreen(ContentPage.translations, Phrase.translations),
          ),
        );
}

/// The sections one after the other, or, when the page has parts, the parts
/// with their sections closed: then the page is its own index.
List<Widget> _sections(BuildContext context, List<PageSection> all) {
  final offered = AppScope.of(context).editions.map((edition) => edition.id);
  final sections = [
    for (final section in all)
      if (section.editions.every(offered.contains)) section,
  ];
  final hasParts = sections.any((section) => section.part != null);
  return [
    for (final section in sections) ...[
      if (section.part case final part?) ...[
        const SizedBox(height: 26),
        _title(context, part),
        const SizedBox(height: 4),
      ],
      if (hasParts)
        FoldingSection(title: section.title, children: _body(section))
      else ...[
        const SizedBox(height: 22),
        _title(context, section.title),
        const SizedBox(height: 2),
        ..._body(section),
      ],
    ],
  ];
}

Widget _title(BuildContext context, String title) => Semantics(
  header: true,
  child: Text(
    title,
    style: Ink.of(context).text(23, strong: true, height: 1.25),
  ),
);

List<Widget> _body(PageSection section) => [
  for (final paragraph in section.paragraphs) Paragraph(paragraph),
  ?switch (section.figure) {
    null => null,
    PageFigure.coinSides => const CoinSides(),
    PageFigure.lineValues => const LineValues(),
    PageFigure.trigrams => const EightTrigrams(),
    PageFigure.linePlaces => const LinePlaces(),
  },
  if (section.compared case final line?) SameLine(line),
];

/// The version in `pubspec.yaml`. A test keeps them equal.
const String appVersion = '0.10.0';

/// What the app is, privacy, safety, version and licences.
class AboutScreen extends StatelessWidget {
  /// The page.
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final texts = Texts.of(context);
    final phrases = texts.phrases;
    return Sheet(
      children: [
        const SizedBox(height: 14),
        const PageTitle(appName),
        const SizedBox(height: 4),
        Text(
          phrases(Phrase.version, {'n': appVersion}),
          style: ink.text(18, color: ink.soft),
        ),
        if (isPreview)
          for (final words in [
            if (texts.language.status != ContentStatus.released) draftNotice,
            ...measures.words,
          ])
            Text(words, style: ink.text(18, color: ink.soft)),
        ..._sections(context, texts.pages[ContentPage.about]!),
        const SizedBox(height: 14),
        TextAction(
          phrases(Phrase.licences),
          onPressed: () => openPage<void>(context, const LicencesScreen()),
        ),
      ],
    );
  }
}

/// The licences of what the app is made of, as their authors wrote them.
class LicencesScreen extends StatefulWidget {
  /// The page.
  const LicencesScreen({super.key});

  @override
  State<LicencesScreen> createState() => _LicencesScreenState();
}

class _LicencesScreenState extends State<LicencesScreen> {
  late final Future<Map<String, List<LicenseEntry>>> _licences = _load();

  static Future<Map<String, List<LicenseEntry>>> _load() async {
    final found = <String, List<LicenseEntry>>{};
    await for (final entry in LicenseRegistry.licenses) {
      for (final package in entry.packages) {
        (found[package] ??= []).add(entry);
      }
    }
    return found;
  }

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    return FutureBuilder(
      future: _licences,
      builder: (context, snapshot) => Sheet(
        children: [
          const SizedBox(height: 14),
          PageTitle(Texts.of(context).phrases(Phrase.licences)),
          const SizedBox(height: 18),
          if (snapshot.data case final licences?)
            for (final package in licences.keys.toList()..sort())
              FoldingSection(
                title: package,
                summary: '',
                children: [
                  for (final entry in licences[package]!)
                    for (final paragraph in entry.paragraphs)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          paragraph.text,
                          locale: const Locale('en', 'GB'),
                          style: ink.text(15, height: 1.35),
                        ),
                      ),
                ],
              ),
        ],
      ),
    );
  }
}

/// The first start: three short pages that can be skipped.
class WelcomeScreen extends StatefulWidget {
  /// Calls [onDone] at the end or when skipped.
  const WelcomeScreen({required this.onDone, super.key});

  /// Goes to the question.
  final VoidCallback onDone;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final texts = Texts.of(context);
    final phrases = texts.phrases;
    final pages = texts.pages[ContentPage.welcome]!;
    final last = _page == pages.length - 1;
    final page = pages[_page];
    return PopScope(
      canPop: _page == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _page--);
      },
      child: Sheet(
        fill: true,
        leading: const Padding(padding: EdgeInsets.all(12), child: Seal()),
        trailing: last
            ? null
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: TextAction(
                  phrases(Phrase.skip),
                  color: ink.soft,
                  onPressed: widget.onDone,
                ),
              ),
        children: [
          const Spacer(),
          Semantics(
            liveRegion: true,
            child: Column(
              key: ValueKey(_page),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PageTitle(page.title),
                const SizedBox(height: 16),
                for (final paragraph in page.paragraphs)
                  Text(unbroken(paragraph), style: ink.text(22, height: 1.4)),
              ],
            ),
          ),
          const Spacer(flex: 2),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: MainAction(
              phrases(last ? Phrase.begin : Phrase.next),
              onPressed: last ? widget.onDone : () => setState(() => _page++),
            ),
          ),
        ],
      ),
    );
  }
}
