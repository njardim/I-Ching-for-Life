import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';
import 'package:iching_core/iching_core.dart';
import 'package:iching_journal/iching_journal.dart';

import '../app.dart';
import '../device.dart';
import '../language.dart';
import '../theme.dart';
import '../widgets/ask_once.dart';
import '../widgets/coin_table.dart';
import '../widgets/controls.dart';
import '../widgets/hexagram.dart';
import '../widgets/room.dart';
import '../widgets/sheet.dart';
import 'reading.dart';

/// Six throws of three virtual coins.
class VirtualCastScreen extends StatefulWidget {
  /// Throws for [question], which may be empty.
  const VirtualCastScreen({required this.question, super.key});

  /// Shown above, and never given to the engine.
  final String question;

  @override
  State<VirtualCastScreen> createState() => _VirtualCastScreenState();
}

class _VirtualCastScreenState extends State<VirtualCastScreen>
    with TickerProviderStateMixin {
  late final VirtualCasting _casting = AppScope.of(
    context,
    listen: false,
  ).newCasting();

  late final AnimationController _flight = AnimationController(
    vsync: this,
    value: 1,
  );
  late final AnimationController _brush = AnimationController(
    vsync: this,
    value: 1,
  );

  List<CoinPose> _from = _resting, _to = _resting;
  StreamSubscription<void>? _shakes;
  int _linesShown = 0;
  bool _landed = true;

  static const List<CoinPose> _resting = [
    CoinPose(CoinFace.yang, .17, .36, -.22),
    CoinPose(CoinFace.yin, .50, .64, .42),
    CoinPose(CoinFace.yang, .83, .30, .95),
  ];

  bool get _busy => _flight.isAnimating || _brush.isAnimating;

  @override
  void initState() {
    super.initState();
    _flight.addListener(_onFlight);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    if (scope.settings.shake) {
      _shakes ??= scope.device.shakes.listen(
        (_) => _throw(),
        // A phone without the sensor still throws by touch.
        onError: (Object _) {},
      );
    } else {
      unawaited(_shakes?.cancel());
      _shakes = null;
    }
  }

  @override
  void dispose() {
    unawaited(_shakes?.cancel());
    _flight.dispose();
    _brush.dispose();
    super.dispose();
  }

  Future<void> _throw() async {
    final route = ModalRoute.of(context);
    if (_busy || _casting.isComplete || !(route?.isCurrent ?? true)) return;
    final AppScope(:settings, :lock) = AppScope.of(context, listen: false);
    // Shaking the phone must not throw what nobody can see.
    if (lock.covered) return;
    final still = MediaQuery.disableAnimationsOf(context);

    // The throw is decided here and now. What follows only shows it.
    final result = _casting.throwCoins();

    setState(() {
      _from = _to;
      _to = CoinPose.scattered(
        result.coins,
        DateTime.now().microsecondsSinceEpoch,
      );
      _landed = false;
    });
    Duration time(int normal, int faster) => still
        ? Duration.zero
        : Duration(milliseconds: settings.faster ? faster : normal);
    await _run(_flight, time(1250, 520));
    if (!mounted) return;
    // Only now: until here the brush still holds the line before this one.
    _brush.value = 0;
    setState(() => _linesShown = _casting.throws.length);
    _play(Sound.brush);
    await _run(_brush, time(720, 280));
    if (mounted) setState(() {});
  }

  /// Runs [controller] from 0 to 1, and gives up quietly if the page closes.
  Future<void> _run(AnimationController controller, Duration duration) async {
    if (duration == Duration.zero) {
      controller.value = 0;
      controller.value = 1;
      return;
    }
    controller.duration = duration;
    await controller
        .forward(from: 0)
        .orCancel
        .catchError((_) {}, test: (error) => error is TickerCanceled);
  }

  void _onFlight() {
    if (_landed || _flight.value < CoinTable.landing) return;
    _landed = true;
    _play(Sound.coins);
    if (AppScope.of(context, listen: false).settings.touch) {
      unawaited(HapticFeedback.mediumImpact());
    }
  }

  void _play(Sound sound) {
    final scope = AppScope.of(context, listen: false);
    if (scope.settings.sound) scope.device.play(sound);
  }

  Future<void> _leave() async {
    final phrases = Texts.of(context).phrases;
    if (_casting.throws.isNotEmpty &&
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
    final consultation = Consultation(
      reading: _casting.read(),
      coins: Coins.virtual,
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
    final throws = _casting.throws.take(_linesShown).toList();
    final height = MediaQuery.sizeOf(context).height;
    final ready = _casting.isComplete && !_busy;
    Widget quiet(Phrase phrase) =>
        Text(phrases(phrase), style: ink.text(17, color: ink.soft));
    Widget prompt(int number) =>
        quiet(Phrase.values.byName('tapThrow${number.clamp(1, lineCount)}'));
    final shake = quiet(Phrase.shakeToo);
    final read = Align(
      alignment: AlignmentDirectional.centerEnd,
      child: MainAction(phrases(Phrase.read), onPressed: _read),
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_leave());
      },
      child: Sheet(
        fill: true,
        children: [
          if (widget.question.isNotEmpty)
            Text(
              widget.question,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ink.text(17, color: ink.soft, italic: true, height: 1.3),
            ),
          const Spacer(),
          SizedBox(
            height: (height * .40).clamp(180, 420),
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 14),
              child: HexagramFigure(
                lines: [for (final thrown in throws) thrown.line],
                reveal: _brush,
              ),
            ),
          ),
          const SizedBox(height: 14),
          // After the last throw the coins open the reading. A screen reader has
          // the words for that, below.
          ExcludeSemantics(
            excluding: ready,
            child: Press(
              label: phrases(Phrase.throwCoins),
              onPressed: ready
                  ? _read
                  : _casting.isComplete
                  ? null
                  : _throw,
              child: SizedBox(
                height: (height * .235).clamp(150, 230),
                child: CoinTable(from: _from, to: _to, flight: _flight),
              ),
            ),
          ),
          const SizedBox(height: 10),
          // The coins and the hexagram above must not move when these words
          // take a line more or a line less.
          RoomFor(
            others: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [prompt(1), shake],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const RoomForSummary(),
                  RoomFor(
                    others: [for (var n = 2; n <= lineCount; n++) prompt(n)],
                    child: read,
                  ),
                ],
              ),
            ],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (throws.isNotEmpty)
                  Semantics(
                    liveRegion: true,
                    child: LineSummary(
                      number: throws.length,
                      thrown: throws.last,
                    ),
                  ),
                if (ready)
                  read
                else if (!_busy) ...[
                  prompt(_linesShown + 1),
                  if (throws.isEmpty && _shakes != null) shake,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows nothing, and takes the height of the tallest [LineSummary].
class RoomForSummary extends StatelessWidget {
  /// Room for any line, whatever the coins say.
  const RoomForSummary({super.key});

  static const List<CoinThrow> _throws = [
    CoinThrow(CoinFace.yin, CoinFace.yin, CoinFace.yin),
    CoinThrow(CoinFace.yin, CoinFace.yin, CoinFace.yang),
    CoinThrow(CoinFace.yin, CoinFace.yang, CoinFace.yang),
    CoinThrow(CoinFace.yang, CoinFace.yang, CoinFace.yang),
  ];

  @override
  Widget build(BuildContext context) => RoomFor(
    others: [
      for (var number = 1; number <= lineCount; number++)
        for (final thrown in _throws)
          LineSummary(number: number, thrown: thrown),
    ],
    child: const SizedBox.shrink(),
  );
}

/// "Line 4   3 + 2 + 3 = 8, young yin, stable".
class LineSummary extends StatelessWidget {
  /// Line [number], which [thrown] made.
  const LineSummary({required this.number, required this.thrown, super.key});

  /// 1 to 6.
  final int number;

  /// The three coins.
  final CoinThrow thrown;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final phrases = Texts.of(context).phrases;
    final line = thrown.line;
    final sum = phrases(Phrase.sum, {
      'a': thrown.first.points,
      'b': thrown.second.points,
      'c': thrown.third.points,
      'sum': line.number,
    });
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 12,
      children: [
        Text(
          phrases(Phrase.line, {'n': number}),
          style: ink.text(24, strong: true, height: 1.25),
        ),
        Text(
          '$sum, ${phrases(phraseOf(line))}',
          style: ink.text(18, color: line.isChanging ? ink.red : ink.soft),
        ),
      ],
    );
  }
}
