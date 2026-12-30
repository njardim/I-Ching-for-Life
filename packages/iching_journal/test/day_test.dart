import 'package:iching_journal/iching_journal.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  test('a day is written and read the same', () {
    expect('${Day.of(DateTime(2026, 3, 9, 23, 59))}', '2026-03-09');
    expect(Day.parse('2026-03-09'), Day.of(DateTime(2026, 3, 9)));
    for (final wrong in ['2026-02-30', '2026-13-01', '26-1-1', '', '٢٠٢٦']) {
      expect(() => Day.parse(wrong), throwsFormatException, reason: wrong);
    }
  });

  test('days are counted across months, leap years and clock changes', () {
    expect('${Day.parse('2026-03-01').plus(-2)}', '2026-02-27');
    expect('${Day.parse('2028-03-01').plus(-1)}', '2028-02-29');
    expect('${Day.parse('2026-12-31').plus(1)}', '2027-01-01');
    // The clock changes on these days in Portugal.
    expect('${Day.parse('2026-03-29').plus(1)}', '2026-03-30');
    expect('${Day.parse('2026-10-25').plus(1)}', '2026-10-26');
  });

  test('a moment keeps the date and the time that the phone showed', () {
    final tokyo = at('2026-12-28 07:30', offset: 9);
    expect('${tokyo.day}', '2026-12-28');
    expect(tokyo.local.hour, 7);
    expect(tokyo.utc, DateTime.utc(2026, 12, 27, 22, 30));

    final newYork = Moment(tokyo.utc, offset: const Duration(hours: -5));
    expect('${newYork.day}', '2026-12-27');
    expect(newYork.local.hour, 17);

    final kathmandu = at('2026-01-01 00:10', offset: 5.75);
    expect(kathmandu.offset.inMinutes, 345);
    expect('${kathmandu.day}', '2026-01-01');
  });

  test('without an offset it takes the zone of the phone', () {
    final now = DateTime(2026, 7, 1, 12, 34);
    final moment = Moment(now);
    expect(moment.offset, now.timeZoneOffset);
    expect(moment.local.hour, 12);
    expect(moment.local.minute, 34);
  });
}
