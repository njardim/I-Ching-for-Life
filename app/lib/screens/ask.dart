import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';
import 'package:iching_core/iching_core.dart';

import '../app.dart';
import '../language.dart';
import '../theme.dart';
import '../widgets/coin_table.dart';
import '../widgets/controls.dart';
import '../widgets/ink_field.dart';
import '../widgets/sheet.dart';
import 'cast_real.dart';
import 'cast_virtual.dart';
import 'contents.dart';
import 'pages.dart';

/// The first page: the question and the way of throwing.
class AskScreen extends StatefulWidget {
  /// The first page.
  const AskScreen({super.key});

  @override
  State<AskScreen> createState() => _AskScreenState();
}

class _AskScreenState extends State<AskScreen> {
  // It lives here, in memory, and nowhere else.
  final TextEditingController _question = TextEditingController();

  static const List<CoinPose> _coins = [
    CoinPose(CoinFace.yin, .16, .40, -.35),
    CoinPose(CoinFace.yang, .49, .62, .5),
    CoinPose(CoinFace.yin, .83, .34, 1.2),
  ];

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  Future<void> _begin() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final question = _question.text.trim();
    final real = AppScope.of(context, listen: false).settings.realCoins;
    final finished = await Navigator.push<bool>(
      context,
      SheetRoute(
        (_) => real
            ? RealCastScreen(question: question)
            : VirtualCastScreen(question: question),
      ),
    );
    // After a reading the page starts again. After a cast that was left, the
    // question is still there.
    if (finished ?? false) _question.clear();
  }

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final phrases = Texts.of(context).phrases;
    final settings = AppScope.of(context).settings;
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    Widget method(Phrase phrase, {required bool real}) => TextAction(
      phrases(phrase),
      selected: settings.realCoins == real,
      strong: settings.realCoins == real,
      color: settings.realCoins == real ? ink.ink : ink.soft,
      onPressed: () => settings.realCoins = real,
    );
    return Sheet(
      fill: true,
      leading: const Padding(padding: EdgeInsets.all(12), child: Seal()),
      trailing: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: TextAction(
          phrases(Phrase.contents),
          color: ink.soft,
          onPressed: () => Navigator.push(
            context,
            SheetRoute<void>((_) => const ContentsScreen()),
          ),
        ),
      ),
      children: [
        const SizedBox(height: 22),
        PageTitle(phrases(Phrase.askTitle), size: 46),
        const SizedBox(height: 24),
        InkField.question(
          controller: _question,
          hint: phrases(Phrase.askField),
        ),
        const Rule(seed: 5),
        const SizedBox(height: 8),
        Text(
          phrases(Phrase.askHelp),
          style: ink.text(17, color: ink.soft, height: 1.38),
        ),
        TextAction(
          phrases(Phrase.askHow),
          size: 17,
          onPressed: () => Navigator.push(
            context,
            SheetRoute<void>(
              (_) => const TextScreen(ContentPage.asking, Phrase.askHow),
            ),
          ),
        ),
        const Spacer(),
        if (!typing)
          // They begin too. A screen reader has the words for it, below.
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: _begin,
            child: ExcludeSemantics(
              child: SizedBox(
                height: 172,
                child: CoinTable(
                  from: _coins,
                  to: _coins,
                  flight: kAlwaysCompleteAnimation,
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          runSpacing: 8,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                method(Phrase.virtualCoins, real: false),
                method(Phrase.realCoins, real: true),
              ],
            ),
            MainAction(phrases(Phrase.begin), onPressed: _begin),
          ],
        ),
      ],
    );
  }
}
