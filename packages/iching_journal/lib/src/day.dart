import 'package:meta/meta.dart';

/// A day of the calendar, without a time and without a time zone.
@immutable
final class Day implements Comparable<Day> {
  /// The day that [time] shows, in whatever zone it is.
  Day.of(DateTime time) : this._(time.year, time.month, time.day);

  /// Reads `2026-12-27`.
  ///
  /// Throws a [FormatException] for anything else.
  factory Day.parse(String text) {
    final match = RegExp(r'^(\d{4})-(\d\d)-(\d\d)$').firstMatch(text);
    if (match != null) {
      final [year, month, date] = [
        for (var i = 1; i <= 3; i++) int.parse(match[i]!),
      ];
      final day = Day.of(DateTime.utc(year, month, date));
      // 31 February would have become 3 March.
      if (day.month == month && day.day == date) return day;
    }
    throw FormatException('Not a day', text);
  }

  const Day._(this.year, this.month, this.day);

  /// The year.
  final int year;

  /// 1 to 12.
  final int month;

  /// 1 to 31.
  final int day;

  /// The day [days] after this one, or before it when negative.
  Day plus(int days) => Day.of(DateTime.utc(year, month, day + days));

  /// Midnight of this day on the phone, for a calendar.
  DateTime get asDateTime => DateTime(year, month, day);

  @override
  int compareTo(Day other) => toString().compareTo(other.toString());

  @override
  bool operator ==(Object other) =>
      other is Day &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  /// `2026-12-27`. In this form days sort as text.
  @override
  String toString() =>
      '${'$year'.padLeft(4, '0')}-${'$month'.padLeft(2, '0')}'
      '-${'$day'.padLeft(2, '0')}';
}

/// An instant and the time zone the phone was in.
///
/// Both are kept, so that a reading made on a journey shows for ever the date
/// and the time that the phone showed then.
@immutable
final class Moment {
  /// The instant of [time], in the zone of the phone unless [offset] says
  /// another one.
  Moment(DateTime time, {Duration? offset})
    : utc = DateTime.fromMillisecondsSinceEpoch(
        time.millisecondsSinceEpoch,
        isUtc: true,
      ),
      offset = Duration(minutes: (offset ?? time.timeZoneOffset).inMinutes);

  /// The instant.
  final DateTime utc;

  /// How far the local time was ahead of UTC, in whole minutes.
  final Duration offset;

  /// What the clock of the phone showed. Use only its fields: it is marked as
  /// UTC so that nobody converts it again.
  DateTime get local => utc.add(offset);

  /// The date that the phone showed.
  Day get day => Day.of(local);

  @override
  bool operator ==(Object other) =>
      other is Moment && other.utc == utc && other.offset == offset;

  @override
  int get hashCode => Object.hash(utc, offset);

  @override
  String toString() => '$utc +${offset.inMinutes} min';
}
