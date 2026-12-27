import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';
import 'package:iching_core/iching_core.dart';
import 'package:iching_journal/iching_journal.dart';

import '../app.dart';
import '../language.dart';
import '../paint/baked.dart';
import '../paint/coin.dart';
import '../theme.dart';
import '../widgets/ask_once.dart';
import '../widgets/calendar.dart';
import '../widgets/controls.dart';
import '../widgets/hexagram.dart';
import '../widgets/room.dart';
import '../widgets/sheet.dart';
import 'cast_virtual.dart';
import 'reading.dart';

/// The user throws their own coins and copies them here, line by line. An old
/// reading is entered here too.
class RealCastScreen extends StatefulWidget {
  /// Enters the coins for [question], which may be empty.
  const RealCastScreen({required this.question, super.key});

  /// Shown above.
  final String question;

  @override
  State<RealCastScreen> createState() => _RealCastScreenState();
}

class _RealCastScreenState extends State<RealCastScreen> {
  final RealCasting _casting = RealCasting();
  int _line = 1;
  bool _old = false;
  late final DateTime _today = DateUtils.dayOf(
    AppScope.of(context, listen: false).now(),
  );
  late DateTime _day = _today;

  bool get _started => _casting.faceOf(line: 1, coin: 1) != null;

  void _turn(int coin) {
    if (AppScope.of(context, listen: false).settings.touch) {
      unawaited(HapticFeedback.selectionClick());
    }
    setState(
      () => _casting.setFace(
        _casting.faceOf(line: _line, coin: coin) == CoinFace.yin
            ? CoinFace.yang
            : CoinFace.yin,
        line: _line,
        coin: coin,
      ),
    );
  }

  Future<void> _leave() async {
    final phrases = Texts.of(context).phrases;
    if (_started &&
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

  void _read() {
    // A second tap while the page changes must not count twice.
    if (_casting.isRead) return;
    final scope = AppScope.of(context, listen: false);
    final moment = Moment(scope.now());
    final reading = _casting.read();
    final consultation = _old
        ? Consultation.old(reading: reading, day: Day.of(_day))
        : Consultation(
            reading: reading,
            coins: Coins.real,
            moment: moment,
            number: scope.journal.count(moment),
          );
    Navigator.pushReplacement(
      context,
      SheetRoute<bool>(
        (_) => ReadingScreen(
          consultation: consultation,
          question: widget.question,
        ),
      ),
      result: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final phrases = Texts.of(context).phrases;
    final throws = _casting.throws;
    final done = throws.length >= _line;
    final height = MediaQuery.sizeOf(context).height;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_leave());
      },
      child: Sheet(
        fill: true,
        children: [
          if (widget.question.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(
                widget.question,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ink.text(17, italic: true, height: 1.3),
              ),
            ),
          Text(
            phrases(Phrase.realHelp),
            style: ink.text(17, color: ink.soft, height: 1.35),
          ),
          const SizedBox(height: 6),
          Text(
            phrases(Phrase.coinRule),
            style: ink.text(17, color: ink.ink, height: 1.35),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: (height * .28).clamp(150, 300),
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 14),
              child: HexagramFigure(
                lines: [for (final thrown in throws) thrown.line],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // The coins below stay still when the words take one line more.
          RoomFor(
            others: const [RoomForSummary()],
            child: Semantics(
              liveRegion: true,
              child: done
                  ? LineSummary(number: _line, thrown: throws[_line - 1])
                  : Text(
                      phrases(Phrase.line, {'n': _line}),
                      style: ink.text(24, strong: true, height: 1.25),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var coin = 1; coin <= coinsPerThrow; coin++)
                Flexible(child: _coin(coin, phrases, ink)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (_line > 1)
                TextAction(
                  phrases(Phrase.realPrevious),
                  color: ink.soft,
                  onPressed: () => setState(() => _line--),
                )
              else
                const SizedBox.square(dimension: touchTarget),
              if (_line < lineCount)
                TextAction(
                  phrases(Phrase.realNext),
                  size: 20,
                  strong: done,
                  color: done ? ink.ink : ink.soft,
                  onPressed: done ? () => setState(() => _line++) : null,
                ),
            ],
          ),
          const Spacer(),
          SwitchLine(
            phrases(Phrase.oldReading),
            help: _old ? phrases(Phrase.oldReadingHelp) : null,
            value: _old,
            onChanged: (value) => setState(() => _old = value),
          ),
          if (_old) ...[
            Text(
              '${phrases(Phrase.oldReadingDate)}: ${phrases.date(_day)}',
              style: ink.text(18, strong: true),
            ),
            Calendar(
              selected: _day,
              today: _today,
              onSelected: (day) => setState(() => _day = day),
            ),
          ],
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: RoomFor(
              others: [MainAction(phrases(Phrase.read), onPressed: _read)],
              child: _casting.isComplete
                  ? MainAction(phrases(Phrase.read), onPressed: _read)
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _coin(int coin, Phrases phrases, Ink ink) {
    final face = _casting.faceOf(line: _line, coin: coin);
    return Press(
      label: phrases(switch (face) {
        null => Phrase.coinEmpty,
        CoinFace.yin => Phrase.coinYin,
        CoinFace.yang => Phrase.coinYang,
      }),
      onPressed: () => _turn(coin),
      child: SizedBox.square(
        dimension: 96,
        child: face == null
            ? CustomPaint(painter: EmptyCoinPainter(ink.soft))
            : CustomPaint(
                painter: CoinShadowPainter(ink),
                child: Baked(key: ValueKey(face), painter: CoinPainter(face)),
              ),
      ),
    );
  }
}
