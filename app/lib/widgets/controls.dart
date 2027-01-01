import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../app.dart';
import '../paint/baked.dart';
import '../paint/brush.dart';
import '../theme.dart';

/// The least side of anything that can be touched.
const double touchTarget = 48;

/// A light touch of the phone, unless the user turned the vibration off.
void tick(BuildContext context) {
  if (AppScope.of(context, listen: false).settings.touch) {
    unawaited(HapticFeedback.selectionClick());
  }
}

/// Anything that can be pressed: by finger, keyboard or screen reader.
class Press extends StatefulWidget {
  /// Calls [onPressed] when pressed; without it, nothing happens and a screen
  /// reader says that it is disabled.
  const Press({
    required this.child,
    required this.onPressed,
    this.label,
    this.selected,
    this.expanded,
    this.toggled,
    this.live = false,
    this.alignment = Alignment.center,
    super.key,
  });

  /// What is seen.
  final Widget child;

  /// What it does.
  final VoidCallback? onPressed;

  /// What a screen reader says instead of the text inside.
  final String? label;

  /// Whether it is the one chosen, when it is one of several.
  final bool? selected;

  /// Whether what it opens is open.
  final bool? expanded;

  /// Whether it is on, when it is a switch.
  final bool? toggled;

  /// Whether a screen reader says it again each time it changes.
  final bool live;

  /// Where [child] stands when the target is larger.
  final AlignmentGeometry alignment;

  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false, _focused = false;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final onPressed = widget.onPressed;
    return Semantics(
      container: true,
      button: widget.toggled == null,
      enabled: onPressed != null,
      label: widget.label,
      selected: widget.selected,
      inMutuallyExclusiveGroup: widget.selected == null ? null : true,
      expanded: widget.expanded,
      toggled: widget.toggled,
      liveRegion: widget.live,
      excludeSemantics: widget.label != null,
      onTap: onPressed,
      child: FocusableActionDetector(
        enabled: onPressed != null,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => onPressed?.call(),
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: onPressed,
          onTapDown: (_) => setState(() => _down = onPressed != null),
          onTapUp: (_) => setState(() => _down = false),
          onTapCancel: () => setState(() => _down = false),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: _focused
                  ? Border.all(color: ink.green, width: 2)
                  : const Border(),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: touchTarget,
                minHeight: touchTarget,
              ),
              child: Align(
                alignment: widget.alignment,
                widthFactor: 1,
                heightFactor: 1,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 90),
                  opacity: _down ? .5 : 1,
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A thin arrow of ink. It turns around in languages written from the right.
class InkArrow extends StatelessWidget {
  /// An arrow of [color], pointing onwards or [back].
  const InkArrow({required this.color, this.back = false, super.key});

  /// Its colour.
  final Color color;

  /// Whether it points back.
  final bool back;

  @override
  Widget build(BuildContext context) => Transform.flip(
    flipX: back != (Directionality.of(context) == TextDirection.rtl),
    child: CustomPaint(size: const Size(26, 16), painter: _Arrow(color)),
  );
}

class _Arrow extends CustomPainter {
  const _Arrow(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round;
    final tip = Offset(size.width, size.height / 2);
    canvas
      ..drawLine(Offset(0, size.height / 2), tip, paint)
      ..drawLine(tip - const Offset(7, 6), tip, paint)
      ..drawLine(tip - const Offset(7, -6), tip, paint);
  }

  @override
  bool shouldRepaint(_Arrow old) => old.color != color;
}

/// The one large action of a page, at its foot.
class MainAction extends StatelessWidget {
  /// Shows [text] with an arrow.
  const MainAction(this.text, {required this.onPressed, super.key});

  /// What it says.
  final String text;

  /// What it does.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final color = onPressed == null ? ink.soft : ink.ink;
    return Press(
      onPressed: onPressed,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.5,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(text, style: ink.text(29, color: color, height: 1.2)),
            ),
            const SizedBox(width: 10),
            ExcludeSemantics(child: InkArrow(color: color)),
          ],
        ),
      ),
    );
  }
}

/// A quiet action in words.
class TextAction extends StatelessWidget {
  /// Shows [text].
  const TextAction(
    this.text, {
    required this.onPressed,
    this.size = 18,
    this.color,
    this.strong = false,
    this.selected,
    this.expanded,
    super.key,
  });

  /// What it says.
  final String text;

  /// What it does.
  final VoidCallback? onPressed;

  /// The size of the text.
  final double size;

  /// The colour of the text: green, unless given.
  final Color? color;

  /// Whether the text is strong.
  final bool strong;

  /// Whether it is the one chosen of several.
  final bool? selected;

  /// Whether what it opens is open.
  final bool? expanded;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    return Press(
      onPressed: onPressed,
      selected: selected,
      expanded: expanded,
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        text,
        style: ink.text(size, color: color ?? ink.green, strong: strong),
      ),
    );
  }
}

/// A few choices in words, of which one is chosen.
class Choices<T> extends StatelessWidget {
  /// Shows the words of [options] and calls [onChosen] with the one touched.
  const Choices({
    required this.options,
    required this.chosen,
    required this.onChosen,
    super.key,
  });

  /// The words for each value.
  final Map<T, String> options;

  /// The one chosen now.
  final T chosen;

  /// Called with the new choice.
  final ValueChanged<T> onChosen;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    return Wrap(
      spacing: 22,
      children: [
        for (final MapEntry(key: value, value: words) in options.entries)
          TextAction(
            words,
            size: 19,
            selected: value == chosen,
            strong: value == chosen,
            color: value == chosen ? ink.green : ink.soft,
            onPressed: () => onChosen(value),
          ),
      ],
    );
  }
}

/// A line that switches something on and off.
class SwitchLine extends StatelessWidget {
  /// Shows [text] and, under it, [help].
  const SwitchLine(
    this.text, {
    required this.value,
    required this.onChanged,
    this.help,
    super.key,
  });

  /// What it switches.
  final String text;

  /// A few words more.
  final String? help;

  /// Whether it is on.
  final bool value;

  /// Called with the opposite of [value].
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    return Press(
      toggled: value,
      onPressed: () {
        onChanged(!value);
        // After it, for the switch of the vibration itself.
        tick(context);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(text, style: ink.text(20, height: 1.25)),
                  if (help case final help?)
                    Text(
                      help,
                      style: ink.text(16, color: ink.soft, height: 1.3),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 18),
            CustomPaint(
              size: const Size(50, 28),
              painter: _SwitchPainter(ink, value),
            ),
          ],
        ),
      ),
    );
  }
}

/// A coin on a string: at the far end and full when on, hollow when off.
class _SwitchPainter extends CustomPainter {
  const _SwitchPainter(this.ink, this.on);

  final Ink ink;
  final bool on;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.height / 2 - 1;
    final middle = size.height / 2;
    final centre = Offset(on ? size.width - r - 1 : r + 1, middle);
    final string = Paint()
      ..color = ink.soft
      ..strokeWidth = 1.4;
    final from = on ? 0.0 : centre.dx + r;
    final to = on ? centre.dx - r : size.width;
    canvas.drawLine(Offset(from, middle), Offset(to, middle), string);
    final hole = Rect.fromCircle(center: centre, radius: r * .28);
    if (on) {
      canvas.drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addOval(Rect.fromCircle(center: centre, radius: r))
          ..addRect(hole),
        Paint()..color = ink.green,
      );
    } else {
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = ink.soft;
      canvas
        ..drawCircle(centre, r - .8, line)
        ..drawRect(hole, line);
    }
  }

  @override
  bool shouldRepaint(_SwitchPainter old) => old.on != on || old.ink != ink;
}

/// What has just happened, which a screen reader says at once.
class News extends StatelessWidget {
  /// Says [text].
  const News(this.text, {super.key});

  /// What happened.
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

/// A thin brushed line between two parts of a page.
class Rule extends StatelessWidget {
  /// Line number [seed], brushed from left to right, or the other way if
  /// [mirrored].
  const Rule({this.seed = 8, this.mirrored = false, super.key});

  /// Which line.
  final int seed;

  /// Whether it runs from right to left, closing what a rule opened above.
  final bool mirrored;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: 10,
      child: Transform.flip(
        flipX: mirrored,
        child: Baked(
          margin: 6,
          painter: StrokePainter(Ink.of(context).ink, seed),
        ),
      ),
    ),
  );
}

/// The seal of the app, 易, "change".
class Seal extends StatelessWidget {
  /// A seal of side [size].
  const Seal({this.size = 28, super.key});

  /// Its side.
  final double size;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: ink.red,
          borderRadius: BorderRadius.circular(size * .09),
        ),
        child: SizedBox.square(
          dimension: size,
          child: Center(
            child: MediaQuery.withNoTextScaling(
              child: Text(
                '易',
                style: ink.chinese(size * .72, color: ink.paper, height: 1),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
