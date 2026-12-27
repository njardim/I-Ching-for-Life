// Writes `test/files/journal-v<n>.db`, a small journal with the schema as it is
// now. Run it once for each version of the schema, before a version of the app
// with it is handed to anybody, and never again for that version:
//
//     dart run tool/write_test_file.dart
import 'dart:io';

import 'package:iching_core/iching_core.dart';
import 'package:iching_journal/iching_journal.dart';
import 'package:iching_journal/src/schema.dart';

void main() {
  final path = 'test/files/journal-v${migrations.length}.db';
  if (File(path).existsSync()) {
    stderr.writeln('$path exists, and must stay as it is.');
    exit(1);
  }
  final moment = Moment(
    DateTime.utc(2026, 12, 27, 17, 5),
    offset: const Duration(hours: 1),
  );
  final reading = Reading.fromNumbers(const [7, 7, 8, 8, 7, 6]);
  final journal = Journal.open(path);
  final id = journal
      .save(
        Consultation(
          reading: reading,
          coins: Coins.virtual,
          moment: moment,
          number: 3,
        ),
        const Remarks(
          question: 'O que devo ver no meu trabalho?',
          notes: 'Falei com a Ana.\nVoltar a ler em março.',
          tags: {Tag.career, Tag.decisions},
        ),
        now: moment,
        contentVersion: '0.3.0',
        language: 'pt-PT',
        texts: const {'hexagram/60': '{"name":"Medida"}'},
      )
      .id;
  // An identifier that a test can name.
  // ignore: invalid_use_of_visible_for_testing_member
  final database = journal.database..execute('PRAGMA foreign_keys = OFF');
  for (final (table, column) in const [
    ('reading', 'id'),
    ('reading_tag', 'reading'),
    ('reading_text', 'reading'),
  ]) {
    database.execute('UPDATE $table SET $column = ? WHERE $column = ?', [
      '000102030405060708090a0b0c0d0e0f',
      id,
    ]);
  }
  journal
    ..save(
      Consultation.old(reading: reading, day: Day.parse('2016-11-30')),
      const Remarks(),
      now: moment,
      contentVersion: '0.3.0',
      language: 'pt-PT',
      texts: const {'hexagram/60': '{"name":"Medida"}'},
    )
    ..close();
}
