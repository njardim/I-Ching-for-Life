import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';

import '../language.dart';
import '../theme.dart';
import 'controls.dart';

/// One month at a time, to choose a day that has already come.
class Calendar extends StatefulWidget {
  /// Shows [selected] and never goes past [today].
  const Calendar({
    required this.selected,
    required this.today,
    required this.onSelected,
    super.key,
  });

  /// The day chosen.
  final DateTime selected;

  /// The last day that can be chosen.
  final DateTime today;

  /// Called with the day pressed.
  final ValueChanged<DateTime> onSelected;

  @override
  State<Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<Calendar> {
  /// Older than any reading a living person made.
  static const int _firstYear = 1900;

  late DateTime _month = DateTime(widget.selected.year, widget.selected.month);

  void _move(int months) =>
      setState(() => _month = DateTime(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final phrases = Texts.of(context).phrases;
    final last = DateTime(_month.year, _month.month + 1, 0).day;
    final offset = _month.weekday - DateTime.monday;
    final cells = <Widget>[
      for (var i = 0; i < 7; i++)
        Semantics(
          label: phrases.weekdays[i],
          excludeSemantics: true,
          child: Center(
            child: Text(
              phrases.weekdayInitials[i],
              style: ink.text(15, color: ink.soft),
            ),
          ),
        ),
      for (var i = 0; i < offset; i++) const SizedBox.shrink(),
      for (var day = 1; day <= last; day++)
        _day(DateTime(_month.year, _month.month, day), ink, phrases),
    ];
    Widget step(int months, Phrase phrase, {required bool enabled}) => Press(
      label: phrases(phrase),
      onPressed: enabled ? () => _move(months) : null,
      child: InkArrow(color: enabled ? ink.ink : ink.soft, back: months < 0),
    );
    final now = DateTime(widget.today.year, widget.today.month);
    return Column(
      children: [
        Row(
          children: [
            step(-1, Phrase.monthBefore, enabled: _month.year > _firstYear),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  '${phrases.months[_month.month - 1]} ${_month.year}',
                  textAlign: TextAlign.center,
                  style: ink.text(19, strong: true),
                ),
              ),
            ),
            step(1, Phrase.monthAfter, enabled: _month.isBefore(now)),
          ],
        ),
        // Old readings can be years away.
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          children: [
            for (final years in const [-10, -1, 1, 10])
              if (_month.year + years >= _firstYear &&
                  !DateTime(_month.year + years, _month.month).isAfter(now))
                TextAction(
                  '${_month.year + years}',
                  size: 17,
                  onPressed: () => _move(12 * years),
                ),
          ],
        ),
        MediaQuery.withClampedTextScaling(
          // Seven columns must fit; the date chosen is written in full above.
          maxScaleFactor: 1.5,
          child: Column(
            children: [
              for (var first = 0; first < cells.length; first += 7)
                Row(
                  children: [
                    for (var i = first; i < first + 7; i++)
                      Expanded(
                        child: i < cells.length
                            ? cells[i]
                            : const SizedBox.shrink(),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _day(DateTime day, Ink ink, Phrases phrases) {
    final enabled = !day.isAfter(widget.today);
    final selected = DateUtils.sameDay(day, widget.selected);
    return Press(
      label: phrases.date(day),
      selected: selected,
      onPressed: enabled ? () => widget.onSelected(day) : null,
      child: Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: selected
            ? BoxDecoration(color: ink.green, shape: BoxShape.circle)
            : null,
        child: Text(
          '${day.day}',
          style: ink.text(
            18,
            height: 1,
            color: selected
                ? ink.paper
                : enabled
                ? ink.ink
                : ink.soft.withValues(alpha: .5),
          ),
        ),
      ),
    );
  }
}

/// Dates without a time.
abstract final class DateUtils {
  /// Whether [a] and [b] are the same day.
  static bool sameDay(DateTime a, DateTime b) => dayOf(a) == dayOf(b);

  /// The day of [time] alone.
  static DateTime dayOf(DateTime time) =>
      DateTime(time.year, time.month, time.day);
}
