import 'package:iching_journal/iching_journal.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  late Journal journal;
  late List<ReadingRecord> records;

  setUpAll(() {
    journal = Journal.inMemory();
    // 60, stable.
    saveIn(
      journal,
      lines: '778878',
      moment: at('2026-12-01 10:00'),
      remarks: const Remarks(
        question: 'O que devo ver nesta DECISÃO?',
        tags: {Tag.decisions, Tag.career},
      ),
    );
    // 60 to 61.
    saveIn(
      journal,
      lines: '778876',
      moment: at('2026-12-10 10:00'),
      remarks: const Remarks(notes: 'Falar com o João', tags: {Tag.family}),
    );
    // 11 to 2.
    saveIn(
      journal,
      lines: '999888',
      moment: at('2026-12-20 10:00'),
      remarks: const Remarks(question: 'A viagem', notes: 'decisao adiada'),
    );
    records = journal.records();
  });
  tearDownAll(() => journal.close());

  List<int> days(Search search) => [
    for (final record in search.among(records)) record.consultation.day.day,
  ];

  test('an empty search finds everything, in the same order', () {
    expect(const Search().isEmpty, isTrue);
    expect(const Search(words: '  ').isEmpty, isTrue);
    expect(days(const Search(words: '  ')), [20, 10, 1]);
  });

  test('words are found without accents, in any case and in any order', () {
    expect(days(const Search(words: 'decisao')), [20, 1]);
    expect(days(const Search(words: ' Decisão ')), [20, 1]);
    expect(days(const Search(words: 'joao falar')), [10]);
    expect(days(const Search(words: 'adiada viagem')), [20]);
    expect(days(const Search(words: 'joao viagem')), isEmpty);
    // As some keyboards write it: the letter and then the accent.
    expect(days(const Search(words: 'Joa\u0303o')), [10]);
  });

  test('by tag, any of those chosen', () {
    expect(days(const Search(tags: {Tag.family})), [10]);
    expect(days(const Search(tags: {Tag.family, Tag.career})), [10, 1]);
    expect(days(const Search(tags: {Tag.travel})), isEmpty);
  });

  test('by date, both ends included', () {
    final tenth = Day.parse('2026-12-10');
    expect(days(Search(from: tenth)), [20, 10]);
    expect(days(Search(to: tenth)), [10, 1]);
    expect(days(Search(from: tenth, to: tenth)), [10]);
  });

  test('by hexagram, and a stable reading has no transformed one', () {
    expect(days(const Search(cast: 60)), [10, 1]);
    expect(days(const Search(transformed: 61)), [10]);
    expect(days(const Search(transformed: 60)), isEmpty);
    expect(days(const Search(cast: 11, transformed: 2)), [20]);
  });

  test('everything given must fit', () {
    expect(days(const Search(cast: 60, words: 'decisao')), [1]);
    expect(days(const Search(cast: 60, tags: {Tag.travel})), isEmpty);
  });

  test('plain text', () {
    expect(plain('ÀÇÃO, É Ñ Œuvre STRAẞE'), 'acao, e n oeuvre strasse');
    expect(plain('節 Привет'), '節 привет');
  });
}
