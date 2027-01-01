import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';
import 'package:iching_core/iching_core.dart';
import 'package:iching_journal/iching_journal.dart';

import '../app.dart';
import '../language.dart';
import '../widgets/ask_once.dart';
import '../widgets/sheet.dart';
import 'reading.dart';

/// What the two pages that throw coins share: the way back, which asks first,
/// and the way to the reading.
mixin CastPage<T extends StatefulWidget> on State<T> {
  /// The throws so far.
  Casting get casting;

  /// The question, which may be empty.
  String get question;

  /// Whether leaving would lose something.
  bool get begun;

  /// The consultation, now that the six lines are there.
  Consultation consult(AppScope scope);

  /// A consultation of [coins] made at this moment.
  Consultation consultNow(AppScope scope, Coins coins) {
    final moment = Moment(scope.now());
    return Consultation(
      reading: casting.read(),
      coins: coins,
      moment: moment,
      number: scope.journal.count(moment),
    );
  }

  /// Opens the reading in the place of this page.
  void read() {
    // A second tap while the page changes must not count twice.
    if (casting.isRead) return;
    final consultation = consult(AppScope.of(context, listen: false));
    Navigator.pushReplacement(
      context,
      SheetRoute<bool>(
        (_) => ReadingScreen(consultation: consultation, question: question),
      ),
      result: true,
    );
  }

  Future<void> _leave() async {
    final phrases = Texts.of(context).phrases;
    if (begun &&
        !await askOnce(
          context,
          title: phrases(Phrase.leaveCastTitle),
          text: phrases(Phrase.leaveCastText),
          yes: phrases(Phrase.leaveCastYes),
          no: phrases(Phrase.leaveCastNo),
        )) {
      return;
    }
    if (mounted) Navigator.pop(context, false);
  }

  /// The page, with [children] from top to bottom. It shows no title: [name] is
  /// what a screen reader says when it opens.
  Widget page(Phrase name, List<Widget> children) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) unawaited(_leave());
    },
    child: SpokenPage(
      name: Texts.of(context).phrases(name),
      child: Sheet(fill: true, children: children),
    ),
  );
}
