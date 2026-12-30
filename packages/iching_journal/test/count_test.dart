import 'package:iching_journal/iching_journal.dart';
import 'package:test/test.dart';

import 'support.dart';

/// The number of the day (specification 5).
void main() {
  late Journal journal;
  setUp(() => journal = Journal.inMemory());
  tearDown(() => journal.close());

  /// The numbers given to consultations at these [moments], in this order.
  List<int> numbers(List<Moment> moments) => [
    for (final moment in moments) journal.countConsultation(moment),
  ];

  List<String> days() => [
    for (final row in journal.database.select(
      'SELECT day FROM day_count ORDER BY day',
    ))
      row['day'] as String,
  ];

  test('starts again at midnight', () {
    expect(
      numbers([
        at('2026-12-27 00:00'),
        at('2026-12-27 23:59'),
        at('2026-12-28 00:00'),
        at('2026-12-28 00:01'),
      ]),
      [1, 2, 1, 2],
    );
  });

  test('a journey west comes back to the same day and goes on', () {
    expect(
      numbers([
        at('2026-12-27 22:00', offset: 9),
        at('2026-12-28 09:00', offset: 9),
        // Tokyo to Honolulu, across the date line.
        at('2026-12-27 15:00', offset: -10),
        at('2026-12-28 08:00', offset: -10),
      ]),
      [1, 1, 2, 2],
    );
  });

  test('two zones that show the same date share its numbers', () {
    expect(
      numbers([
        at('2026-12-27 01:00', offset: 1),
        at('2026-12-27 00:30'),
        at('2026-12-27 02:00', offset: 1),
      ]),
      [1, 2, 3],
    );
  });

  test('an hour that comes twice is still one day', () {
    // Lisbon, 25 October 2026: at 2:00 it is 1:00 again.
    expect(
      numbers([
        at('2026-10-25 01:30', offset: 1),
        at('2026-10-25 01:30'),
        at('2026-10-25 23:30'),
        at('2026-10-26 00:10'),
      ]),
      [1, 2, 3, 1],
    );
  });

  test('an hour that does not exist changes nothing', () {
    // Lisbon, 29 March 2026: after 0:59 comes 2:00.
    expect(
      numbers([at('2026-03-29 00:59'), at('2026-03-29 02:00', offset: 1)]),
      [1, 2],
    );
  });

  test('a clock set back never repeats a number of the same date', () {
    expect(
      numbers([
        at('2026-12-27 10:00'),
        at('2026-12-27 11:00'),
        // One hour, one day and one year back.
        at('2026-12-27 10:00'),
        at('2026-12-26 10:00'),
        at('2025-12-27 10:00'),
        at('2025-12-27 10:01'),
        // And right again.
        at('2026-12-27 12:00'),
        at('2026-12-26 12:00'),
      ]),
      [1, 2, 3, 1, 1, 2, 4, 2],
    );
  });

  test('keeps the last days only', () {
    numbers([for (var day = 20; day <= 27; day++) at('2026-12-$day 12:00')]);
    expect(days(), ['2026-12-25', '2026-12-26', '2026-12-27']);
    journal.forgetOldCounts(Day.parse('2027-01-01'));
    expect(days(), isEmpty);
    // Only a date and a count, nothing about what was asked.
    expect(
      [
        for (final row in journal.database.select(
          'PRAGMA table_info(day_count)',
        ))
          row['name'],
      ],
      ['day', 'count'],
    );
  });

  test('a saved reading counts even when its count was forgotten', () {
    saveIn(journal, moment: at('2026-12-27 10:00'), number: 4);
    expect(numbers([at('2026-12-27 11:00')]), [5]);
  });

  test('an old reading does not count, on its date or today', () {
    saveIn(
      journal,
      consultation: Consultation.old(
        reading: readingOf('778876'),
        day: Day.parse('2026-12-27'),
      ),
    );
    expect(numbers([at('2026-12-27 11:00')]), [1]);
  });
}
