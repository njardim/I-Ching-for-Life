import 'dart:io';

import 'package:iching_journal/iching_journal.dart';
import 'package:iching_journal/src/schema.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  late Directory folder;
  late String path;
  setUp(() {
    folder = Directory.systemTemp.createTempSync('journal');
    path = '${folder.path}/journal.db';
  });
  tearDown(() => folder.deleteSync(recursive: true));

  /// Opens the file, does [work] and closes it, as one run of the app.
  T run<T>(T Function(Journal journal) work, {String? file}) {
    final journal = Journal.open(file ?? path);
    try {
      return work(journal);
    } finally {
      journal.close();
    }
  }

  const remarks = Remarks(
    question: 'O que devo ver no meu trabalho?',
    notes: 'Falei com a Ana.\nVoltar a ler em março.',
    tags: {Tag.career, Tag.decisions},
  );
  final moment = at('2026-12-27 18:05', offset: 1);

  void expectSame(ReadingRecord found, ReadingRecord saved) {
    expect(found.id, saved.id);
    expect(found.remarks, saved.remarks);
    expect(found.contentVersion, saved.contentVersion);
    expect(found.language, saved.language);
    final (a, b) = (found.consultation, saved.consultation);
    expect(a.reading.lines, b.reading.lines);
    expect(a.coins, b.coins);
    expect(a.day, b.day);
    expect(a.moment, b.moment);
    expect(a.number, b.number);
  }

  test('a record is all there after the app closes', () {
    final texts = {'hexagram/60': '{"a":1}', 'classic/60': '節亨苦節不可貞'};
    final saved = run(
      (journal) => saveIn(
        journal,
        lines: '996696',
        moment: moment,
        number: 3,
        remarks: remarks,
        texts: texts,
      ),
    );
    run((journal) {
      expectSame(journal.records().single, saved);
      expect(journal.textsOf(saved.id), texts);
    });
    expect(saved.id, matches(RegExp(r'^[0-9a-f]{32}$')));
    expect(saved.consultation.reading.transformed.number, 56);
  });

  test('an old reading has its date, and neither a time nor a number', () {
    run((journal) {
      saveIn(
        journal,
        moment: moment,
        consultation: Consultation.old(
          reading: readingOf('666666'),
          day: Day.parse('2016-11-30'),
        ),
      );
      final found = journal.records().single.consultation;
      expect(found.isOld, isTrue);
      expect('${found.day}', '2016-11-30');
      expect(found.moment, isNull);
      expect(found.number, isNull);
      expect(found.coins, Coins.real);
    });
  });

  test('the question, the notes and the tags can change, and nothing else', () {
    run((journal) {
      final other = saveIn(journal, remarks: remarks);
      final saved = saveIn(journal, moment: moment, remarks: remarks);
      const later = Remarks(notes: 'Outra coisa', tags: {Tag.home});
      journal.change(saved.id, later, now: at('2027-01-02 08:00'));
      final found = {for (final r in journal.records()) r.id: r};
      expect(found[saved.id]!.remarks, later);
      expect(found[saved.id]!.consultation.moment, moment);
      expectSame(found[other.id]!, other);
      expect(
        () => journal.change('nobody', later, now: moment),
        throwsArgumentError,
      );
    });
  });

  test('the latest comes first, and an old one after the rest of its day', () {
    run((journal) {
      final ids = {
        'old': saveIn(
          journal,
          consultation: Consultation.old(
            reading: readingOf('778876'),
            day: Day.parse('2026-12-27'),
          ),
        ).id,
        'morning': saveIn(journal, moment: at('2026-12-27 08:00')).id,
        'next day': saveIn(journal, moment: at('2026-12-28 08:00')).id,
        'evening': saveIn(journal, moment: at('2026-12-27 20:00')).id,
      };
      final names = {
        for (final MapEntry(:key, :value) in ids.entries) value: key,
      };
      expect(
        [for (final record in journal.records()) names[record.id]],
        ['next day', 'evening', 'morning', 'old'],
      );
    });
  });

  test('a text shown twice is stored once, and goes with its last reading', () {
    run((journal) {
      int stored() =>
          journal.database.select('SELECT count(*) AS n FROM text').single['n']
              as int;
      final first = saveIn(journal, texts: {'a': '1', 'b': '2'});
      final second = saveIn(journal, texts: {'a': '1', 'b': 'changed'});
      final english = saveIn(journal, language: 'en-GB', texts: {'a': '1'});
      expect(stored(), 4);
      expect(journal.textsOf(first.id), {'a': '1', 'b': '2'});
      expect(journal.textsOf(second.id), {'a': '1', 'b': 'changed'});

      journal.delete(first.id);
      expect(journal.textsOf(second.id), {'a': '1', 'b': 'changed'});
      expect(stored(), 3);
      journal
        ..delete(second.id)
        ..delete(english.id);
      expect(stored(), 0);
      expect(journal.records(), isEmpty);
    });
  });

  test('what is deleted is no longer in the file', () {
    const secret = 'uma pergunta que ninguém deve ver';
    String bytes() => String.fromCharCodes(File(path).readAsBytesSync());
    // As the file holds it, in UTF-8.
    const part = 'uma pergunta que ningu';
    final id = run(
      (journal) => saveIn(
        journal,
        remarks: const Remarks(question: secret, notes: secret),
      ).id,
    );
    expect(bytes(), contains(part));
    run((journal) => journal.delete(id));
    expect(bytes(), isNot(contains(part)));
    expect(folder.listSync(), hasLength(1), reason: 'no file beside it');
  });

  test('a full phone changes nothing and says so', () {
    run((journal) {
      final kept = saveIn(journal, remarks: remarks);
      final pages = journal.database.select('PRAGMA page_count').single;
      journal.database.execute(
        'PRAGMA max_page_count = ${pages['page_count']}',
      );
      final long = 'x' * 100000;
      expect(
        () => saveIn(journal, remarks: Remarks(notes: long)),
        throwsA(isA<SqliteException>()),
      );
      expect(
        () => journal.change(kept.id, Remarks(notes: long), now: moment),
        throwsA(isA<SqliteException>()),
      );
      expectSame(journal.records().single, kept);
      // And it goes on working.
      expect(journal.countConsultation(moment), 2);
    });
  });

  test('a file that is not a journal is left as it is', () {
    File(path).writeAsStringSync('something else ' * 100);
    final before = File(path).readAsBytesSync();
    expect(() => Journal.open(path), throwsA(isA<SqliteException>()));
    expect(File(path).readAsBytesSync(), before);
  });

  test('a journal of a newer app is left as it is', () {
    run((journal) {
      saveIn(journal);
      journal.database.userVersion = migrations.length + 1;
    });
    final before = File(path).readAsBytesSync();
    expect(() => Journal.open(path), throwsA(isA<NewerJournalException>()));
    expect(File(path).readAsBytesSync(), before);
  });

  test('a tag of a newer app stays, though this one does not know it', () {
    run((journal) {
      final id = saveIn(journal, remarks: remarks).id;
      journal.database.execute('INSERT INTO reading_tag VALUES (?, ?)', [
        id,
        'garden',
      ]);
      expect(journal.records().single.remarks.tags, remarks.tags);
      journal.change(id, const Remarks(), now: moment);
      expect(
        journal.database.select('SELECT tag FROM reading_tag').single['tag'],
        'garden',
      );
    });
  });

  test('the names that are stored never change', () {
    // The table in section 5 of the specification.
    expect(
      [for (final tag in Tag.values) tag.name],
      [
        ...['family', 'love', 'friendship', 'career', 'finance', 'business'],
        ...['studies', 'home', 'wellbeing', 'growth', 'decisions', 'change'],
        ...['conflict', 'travel', 'creativity', 'spirituality'],
      ],
    );
    expect([for (final coins in Coins.values) coins.name], ['virtual', 'real']);
  });

  group('a file of an older version opens with everything in it', () {
    // One file for each version the schema had, made by that version.
    for (var version = 1; version <= migrations.length; version++) {
      test('$version', () {
        File('test/files/journal-v$version.db').copySync(path);
        run((journal) {
          expect(journal.database.userVersion, migrations.length);
          final [today, old] = journal.records();
          expect(today.id, '000102030405060708090a0b0c0d0e0f');
          expect(today.remarks, remarks);
          expect(today.contentVersion, '0.3.0');
          expect(today.language, 'pt-PT');
          expect(today.consultation.moment, moment);
          expect(today.consultation.number, 3);
          expect(today.consultation.reading.cast.number, 60);
          expect(journal.textsOf(today.id), {
            'hexagram/60': '{"name":"Medida"}',
          });
          expect(old.consultation.isOld, isTrue);
          expect('${old.consultation.day}', '2016-11-30');
          expect(journal.countConsultation(moment), 4);
        });
      });
    }
  });
}
