import 'package:iching_core/iching_core.dart';
import 'package:iching_journal/iching_journal.dart';

/// Six values as digits, bottom first: `778876`.
Reading readingOf(String lines) =>
    Reading.fromNumbers(lines.split('').map(int.parse));

/// A moment written as the phone shows it, [offset] hours ahead of UTC.
Moment at(String local, {num offset = 0}) {
  final ahead = Duration(minutes: (offset * 60).round());
  return Moment(DateTime.parse('${local}Z').subtract(ahead), offset: ahead);
}

/// Saves a reading with only what a test cares about.
ReadingRecord saveIn(
  Journal journal, {
  String lines = '778876',
  Consultation? consultation,
  Moment? moment,
  int? number = 1,
  Remarks remarks = const Remarks(),
  String language = 'pt-PT',
  Map<String, String> texts = const {'hexagram/60': '{"name":"Medida"}'},
}) {
  final now = moment ?? at('2026-12-27 18:05');
  return journal.save(
    consultation ??
        Consultation(
          reading: readingOf(lines),
          coins: Coins.virtual,
          moment: now,
          number: number,
        ),
    remarks,
    now: now,
    contentVersion: '0.3.0',
    language: language,
    texts: texts,
  );
}
