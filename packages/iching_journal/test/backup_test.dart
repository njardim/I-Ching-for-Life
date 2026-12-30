import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:iching_journal/iching_journal.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

import 'support.dart';

/// Everything in the tables that matter, to see what changed.
Map<String, List<Map<String, Object?>>> dump(Journal journal) => {
  for (final (name, query) in const [
    ('reading', 'SELECT * FROM reading ORDER BY id'),
    ('tag', 'SELECT * FROM reading_tag ORDER BY reading, tag'),
    (
      'text',
      'SELECT reading, language, name, body FROM reading_text '
          'JOIN text ON text.id = reading_text.text '
          'ORDER BY reading, language, name',
    ),
    ('day', 'SELECT * FROM day_count ORDER BY day'),
  ])
    name: [
      for (final row in journal.database.select(query)) {...row},
    ],
};

/// The way of a backup through its bytes.
BackupContent carried(Journal journal) =>
    BackupContent.decode(journal.backUp().encode());

Matcher failsWith(BackupProblem problem) => throwsA(
  isA<BackupException>().having((e) => e.problem, 'problem', problem),
);

void main() {
  group('the first bytes', () {
    final random = Uint8List.fromList(List.generate(28, (i) => i + 100));
    final header = BackupHeader.fresh(random);

    test('say everything that is needed to open the rest', () {
      final file = header.fileWith(Uint8List.fromList(List.filled(20, 7)));
      expect(file, [
        ...ascii.encode('IChingB'),
        1,
        // 600 000.
        0, 9, 39, 192,
        ...random,
        ...List.filled(20, 7),
      ]);
      final read = BackupHeader.read(file);
      expect(read.iterations, 600000);
      expect(read.salt, random.sublist(0, 16));
      expect(read.nonce, random.sublist(16));
      expect(read.bytes, header.bytes);
      expect(read.sealedIn(file), List.filled(20, 7));
    });

    test('tell a backup from any other file', () {
      final file = header.fileWith(Uint8List(16));
      Uint8List changed(int at, List<int> bytes) =>
          Uint8List.fromList(file)..setAll(at, bytes);
      for (final other in [
        Uint8List(0),
        Uint8List(500),
        utf8.encode('IChing'),
        utf8.encode('IChingB'),
        // Cut short.
        Uint8List.sublistView(file, 0, file.length - 1),
        changed(0, [0]),
        changed(7, [0]),
        // Nothing to stir, or work for hours.
        changed(8, [0, 0, 0, 0]),
        changed(8, [255, 255, 255, 255]),
      ]) {
        expect(
          () => BackupHeader.read(other),
          failsWith(BackupProblem.notBackup),
        );
      }
      expect(
        () => BackupHeader.read(changed(7, [2])),
        failsWith(BackupProblem.newer),
      );
    });
  });

  group('a restore', () {
    late Journal journal, other;

    setUp(() {
      journal = Journal.inMemory();
      other = Journal.inMemory();
      addTearDown(journal.close);
      addTearDown(other.close);
    });

    test('brings back every reading as it was', () {
      saveIn(
        journal,
        lines: '996696',
        number: 3,
        moment: at('2026-12-27 00:15', offset: 5.5),
        remarks: const Remarks(
          question: 'O que devo ver? “Ação” 易 🪙',
          notes: 'Uma linha.\nOutra.',
          tags: {Tag.career, Tag.change},
        ),
      );
      saveIn(
        journal,
        consultation: Consultation.old(
          reading: readingOf('777777'),
          day: Day.parse('1999-02-28'),
        ),
        language: 'en-GB',
        texts: const {'hexagram/1': '{"name":"The Creative Power"}'},
      );
      final third = saveIn(journal);
      // A tag that only a newer app knows.
      journal.database.execute(
        'INSERT INTO reading_tag (reading, tag) VALUES (?, ?)',
        [third.id, 'from_the_future'],
      );
      journal.countConsultation(at('2026-12-27 18:05'));

      expect(other.restore(carried(journal)), (added: 3, known: 0));
      expect(dump(other), {...dump(journal), 'day': <Object>[]});
      expect(
        [for (final record in other.records()) record.id],
        [for (final record in journal.records()) record.id],
      );
      // The text that two readings share is stored once.
      expect(other.database.select('SELECT * FROM text'), hasLength(2));
    });

    test('leaves alone what is already here', () {
      final kept = saveIn(journal, remarks: const Remarks(notes: 'Antes.'));
      final deleted = saveIn(journal);
      final backup = carried(journal);
      journal
        ..change(
          kept.id,
          const Remarks(notes: 'Depois.', tags: {Tag.love}),
          now: at('2026-12-28 09:00'),
        )
        ..delete(deleted.id);
      final onlyHere = saveIn(journal);

      expect(journal.restore(backup), (added: 1, known: 1));
      expect(
        {for (final record in journal.records()) record.id},
        {kept.id, deleted.id, onlyHere.id},
      );
      expect(
        journal.records().singleWhere((r) => r.id == kept.id).remarks,
        const Remarks(notes: 'Depois.', tags: {Tag.love}),
      );

      final before = dump(journal);
      expect(journal.restore(backup), (added: 0, known: 2));
      expect(dump(journal), before);
    });

    test('does not repeat a number of the day', () {
      final now = at('2026-12-27 18:05');
      saveIn(journal, number: 4, moment: now);
      other
        ..countConsultation(now)
        ..restore(carried(journal));
      expect(other.countConsultation(now), 5);
    });

    test('changes nothing when what is inside makes no sense', () {
      saveIn(journal, remarks: const Remarks(tags: {Tag.home}));
      saveIn(journal, lines: '999999');
      saveIn(other, remarks: const Remarks(notes: 'Fica.'));
      final before = dump(other);
      final good = jsonDecode(
        utf8.decode(journal.backUp().encode()),
      ) as Map<String, Object?>;

      void refuses(String why, void Function(Map<String, Object?> last) spoil) {
        final copy = jsonDecode(jsonEncode(good)) as Map<String, Object?>;
        spoil((copy['readings']! as List).last as Map<String, Object?>);
        expect(
          () => other.restore(
            BackupContent.decode(utf8.encode(jsonEncode(copy))),
          ),
          failsWith(BackupProblem.damaged),
          reason: why,
        );
        expect(dump(other), before, reason: why);
      }

      for (final MapEntry(key: column, value: values) in {
        'id': [null, 'same'],
        'day': [null, 'ontem', '2026-02-31', 5],
        'made_at': [null, 'agora', 1.5, 9000000000000000000, true],
        'utc_offset': [null, 'x'],
        'number': [0, 'x'],
        'coins': [null, 'gold'],
        'lines': [null, '77', '777775', '7777777'],
        'question': [null],
        'notes': [
          null,
          ['a'],
        ],
        'language': [null],
        'content_version': [null],
        'changed_at': [null, 'x'],
        'tags': [
          null,
          'home',
          [1],
          ['home', 'home'],
        ],
        'texts': [
          null,
          [-1],
          [99],
          ['0'],
        ],
      }.entries) {
        for (final value in values) {
          refuses('$column = $value', (last) {
            last[column] = value;
            if (value == 'same') {
              last['id'] = ((good['readings']! as List).first as Map)['id'];
            }
          });
        }
        // A reading may have no number.
        if (column != 'number') {
          refuses('no $column', (last) => last.remove(column));
        }
      }

      for (final bytes in [
        Uint8List(0),
        Uint8List.fromList([0xff, 0xfe]),
        utf8.encode('[]'),
        utf8.encode('{}'),
        utf8.encode('{"readings": [], "texts": 1}'),
        utf8.encode('{"readings": [1], "texts": []}'),
      ]) {
        expect(
          () => BackupContent.decode(bytes),
          failsWith(BackupProblem.damaged),
        );
      }
    });

    test('of a full phone changes nothing', () {
      for (var i = 0; i < 30; i++) {
        saveIn(journal, remarks: Remarks(notes: 'n' * 4000));
      }
      saveIn(other);
      final before = dump(other);
      final pages = other.database.select('PRAGMA page_count').single.values;
      other.database.execute(
        'PRAGMA max_page_count = ${(pages.first! as int) + 4}',
      );
      expect(
        () => other.restore(carried(journal)),
        throwsA(isA<SqliteException>()),
      );
      expect(dump(other), before);
    });
  });

  test('deleting everything leaves nothing in the file', () {
    final folder = Directory.systemTemp.createTempSync('journal');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File('${folder.path}/journal.db');
    final journal = Journal.open(file.path);
    addTearDown(journal.close);
    final now = at('2026-12-27 18:05');
    journal.countConsultation(now);
    saveIn(
      journal,
      remarks: const Remarks(notes: 'segredo', tags: {Tag.love}),
      texts: const {'hexagram/60': 'texto mostrado'},
    );
    bool holds(String words) =>
        latin1.decode(file.readAsBytesSync()).contains(words);
    expect(holds('segredo'), isTrue);

    journal.deleteAll();
    expect(dump(journal).values, everyElement(isEmpty));
    expect(journal.database.select('SELECT * FROM text'), isEmpty);
    expect(holds('segredo'), isFalse);
    expect(holds('texto mostrado'), isFalse);
    expect(journal.countConsultation(now), 1);
  });
}
