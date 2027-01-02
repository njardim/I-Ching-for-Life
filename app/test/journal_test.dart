import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iching/screens/hexagrams.dart';
import 'package:iching/screens/journal.dart';
import 'package:iching/screens/record.dart';
import 'package:iching/screens/save.dart';
import 'package:iching/widgets/hexagram.dart';
import 'package:iching/widgets/passage.dart';
import 'package:iching_core/iching_core.dart';
import 'package:iching_journal/iching_journal.dart';

import 'support.dart';

const _sixtyLine3 = [
  LineValue.youngYang,
  LineValue.youngYang,
  LineValue.oldYin,
  LineValue.youngYin,
  LineValue.youngYang,
  LineValue.youngYin,
];

/// A phone that cannot give the app a folder.
class _NoFolder extends FakeDevice {
  @override
  Future<String> journalFolder() async =>
      throw PlatformException(code: 'folder');
}

void main() {
  setUpAll(loadFonts);

  /// Asks [question] and reads the answer.
  Future<void> consult(WidgetTester tester, [String question = '']) async {
    await tester.enterText(find.byType(EditableText), question);
    await press(tester, find.text('Começar'));
    await throwAll(tester);
    await press(tester, find.text('Ler'));
  }

  /// Saves the reading that is open, and goes back to the first page.
  Future<void> save(
    WidgetTester tester, {
    List<String> topics = const [],
    String notes = '',
  }) async {
    await press(tester, find.text('Guardar'));
    for (final topic in topics) {
      await press(tester, find.text(topic));
    }
    await tester.enterText(find.byType(EditableText).last, notes);
    await press(tester, find.text('Guardar'));
    expect(find.text('Guardada no diário.'), findsOneWidget);
    await goBack(tester);
  }

  Future<void> openJournal(WidgetTester tester) async {
    await press(tester, find.text('Índice'));
    await press(tester, find.text('Diário'));
  }

  /// Closes the app and opens it again on the same [phone].
  Future<void> reopen(
    WidgetTester tester,
    FakeDevice phone, {
    List<Locale> languages = const [Locale('pt', 'PT')],
    List<LineValue>? coins,
    DateTime? now,
  }) async {
    await tester.pumpWidget(const SizedBox());
    await openApp(
      tester,
      device: phone,
      languages: languages,
      coins: coins,
      now: now,
    );
  }

  /// What the file holds, read without the app.
  List<ReadingRecord> inFile(FakeDevice phone) {
    final journal = Journal.open('${phone.folder.path}/journal.db');
    try {
      return journal.records();
    } finally {
      journal.close();
    }
  }

  testWidgets('a reading is saved with what the user wrote, and stays', (
    tester,
  ) async {
    final phone = await openApp(tester, coins: _sixtyLine3);
    const question = 'O que devo ver no meu trabalho?';
    await consult(tester, question);
    await press(tester, find.text('Guardar'));
    expect(find.text('60, Medida'), findsOneWidget);
    expect(
      find.text('27 de dezembro de 2026, 18:00\n1.ª consulta do dia'),
      findsOneWidget,
    );
    expect(find.text(question), findsOneWidget);
    await press(tester, find.text('Decisões'));
    await press(tester, find.text('Carreira'));
    await press(tester, find.text('Viagens'));
    await press(tester, find.text('Viagens'));
    await tester.enterText(find.byType(EditableText).last, ' Falei com a Ana ');
    await press(tester, find.text('Guardar'));

    final record = inFile(phone).single;
    expect(record.remarks.question, question);
    expect(record.remarks.notes, 'Falei com a Ana');
    expect(record.remarks.tags, {Tag.career, Tag.decisions});
    expect(record.consultation.reading.lines, _sixtyLine3);
    expect(record.consultation.coins, Coins.virtual);
    expect(record.consultation.number, 1);
    expect(record.language, 'pt-PT');

    // Nothing is asked on the way back: the reading is safe.
    await goBack(tester);
    expect(find.text('Qual é a sua pergunta?'), findsOneWidget);

    await reopen(tester, phone);
    await openJournal(tester);
    await press(tester, find.text(question));
    expect(find.text('Guardada no diário.'), findsNothing);
    expect(find.text('Carreira, Decisões'), findsOneWidget);
    expect(find.text('Falei com a Ana'), findsOneWidget);
    expect(find.text('Prevalece a linha 3'), findsOneWidget);
    expect(find.text('Ver o texto da altura'), findsNothing);

    // Whatever is written above the answer, the hexagram stands where it does
    // on its own page.
    final figure = find.byType(HexagramFigure);
    final place = tester.getRect(figure);
    await press(tester, find.text('Ver este hexagrama'));
    expect(find.byType(HexagramScreen), findsOneWidget);
    expect(tester.getRect(figure), place);
  });

  testWidgets('leaving a reading offers to save it', (tester) async {
    final phone = await openApp(tester, coins: _sixtyLine3);
    await consult(tester);
    await goBack(tester);
    await press(tester, find.text('Continuar a ler'));
    expect(find.text('Prevalece a linha 3'), findsOneWidget);
    await press(tester, find.text('Terminar'));
    await press(tester, find.text('Guardar').last);
    expect(find.byType(SaveScreen), findsOneWidget);

    // Going back from there loses nothing, and does not ask without need.
    await goBack(tester);
    expect(find.text('Prevalece a linha 3'), findsOneWidget);
    await goBack(tester);
    await press(tester, find.text('Deixar'));
    expect(find.text('Qual é a sua pergunta?'), findsOneWidget);
    expect(inFile(phone), isEmpty);
    await openJournal(tester);
    expect(
      find.textContaining('Ainda não guardou nenhuma leitura'),
      findsOneWidget,
    );
  });

  testWidgets('a reading that is not saved leaves only its number', (
    tester,
  ) async {
    final phone = await openApp(tester, coins: _sixtyLine3);
    const question = 'Uma pergunta que ninguém deve encontrar';
    await consult(tester, question);
    await goBack(tester);
    await press(tester, find.text('Deixar'));
    await tester.pumpWidget(const SizedBox());
    for (final file in phone.folder.listSync().whereType<File>()) {
      final bytes = String.fromCharCodes(file.readAsBytesSync());
      expect(bytes, isNot(contains('Uma pergunta')), reason: file.path);
    }

    await reopen(tester, phone, coins: _sixtyLine3);
    await consult(tester);
    await press(tester, find.text('Guardar'));
    expect(find.textContaining('2.ª consulta do dia'), findsOneWidget);
  });

  testWidgets('two taps on Read count once', (tester) async {
    final phone = await openApp(tester, coins: _sixtyLine3);
    await press(tester, find.text('Começar'));
    await throwAll(tester);
    final read = tester.getCenter(find.text('Ler'));
    await tester.tapAt(read);
    await tester.tapAt(read);
    await tester.pumpAndSettle();
    await save(tester);
    await consult(tester);
    await save(tester);
    expect(
      [for (final record in inFile(phone)) record.consultation.number],
      [2, 1],
    );
  });

  testWidgets('an old reading has its date, and does not count', (
    tester,
  ) async {
    final phone = await openApp(
      tester,
      device: FakeDevice({'welcomed': true, 'realCoins': true}),
      size: const Size(390, 1500),
    );
    await press(tester, find.text('Começar'));
    await press(tester, find.text('É uma leitura antiga'));
    await press(tester, find.text('9'));
    await enterRealCoins(tester, List.filled(6, '223'));
    await press(tester, find.text('Ler'));
    await press(tester, find.text('Guardar'));
    expect(find.text('Leitura de 9 de dezembro de 2026'), findsOneWidget);
    expect(find.textContaining('consulta do dia'), findsNothing);
    await press(tester, find.text('Guardar'));
    await goBack(tester);

    await press(tester, find.text('Começar'));
    await enterRealCoins(tester, List.filled(6, '223'));
    await press(tester, find.text('Ler'));
    await save(tester);
    final [today, old] = inFile(phone);
    expect(old.consultation.isOld, isTrue);
    expect('${old.consultation.day}', '2026-12-09');
    expect(old.consultation.number, isNull);
    expect(today.consultation.coins, Coins.real);
    expect(today.consultation.number, 1);
  });

  testWidgets('what the user wrote can change, and what the coins said not', (
    tester,
  ) async {
    final phone = await openApp(tester, coins: _sixtyLine3);
    await consult(tester, 'Antes');
    await save(tester, topics: ['Casa'], notes: 'Uma nota');
    final before = inFile(phone).single;
    await openJournal(tester);
    await press(tester, find.text('Antes'));
    await press(tester, find.text('Editar pergunta, temas e notas'));
    await tester.enterText(find.byType(EditableText).first, 'Depois');
    await press(tester, find.text('Casa'));
    await press(tester, find.text('Estudos'));

    // Going back asks first, for there is something to lose.
    await goBack(tester);
    expect(find.text('Sair sem guardar?'), findsOneWidget);
    await press(tester, find.text('Continuar a escrever'));
    await press(tester, find.text('Guardar'));
    expect(find.byType(RecordScreen), findsOneWidget);
    expect(find.text('Depois'), findsOneWidget);
    expect(find.text('Estudos'), findsOneWidget);

    final after = inFile(phone).single;
    expect(after.id, before.id);
    expect(after.remarks.question, 'Depois');
    expect(after.remarks.notes, 'Uma nota');
    expect(after.remarks.tags, {Tag.studies});
    expect(after.consultation.reading.lines, _sixtyLine3);
    expect(after.consultation.number, before.consultation.number);

    // The other way out changes nothing.
    await press(tester, find.text('Editar pergunta, temas e notas'));
    await tester.enterText(find.byType(EditableText).first, 'Nunca');
    await goBack(tester);
    await press(tester, find.text('Sair'));
    expect(find.text('Depois'), findsOneWidget);
    await goBack(tester);
    expect(find.text('Depois'), findsOneWidget);
    expect(find.text('Antes'), findsNothing);
  });

  testWidgets('deleting asks once and is for good', (tester) async {
    final phone = await openApp(tester, coins: _sixtyLine3);
    await consult(tester, 'Uma');
    await save(tester);
    await consult(tester, 'Outra');
    await save(tester);
    await openJournal(tester);
    await press(tester, find.text('Uma'));
    await press(tester, find.text('Apagar'));
    await press(tester, find.text('Manter'));
    expect(inFile(phone), hasLength(2));
    await press(tester, find.text('Apagar'));
    await press(tester, find.text('Apagar').last);
    expect(find.byType(JournalScreen), findsOneWidget);
    expect(find.text('Uma'), findsNothing);
    expect(find.text('Outra'), findsOneWidget);
    expect(inFile(phone).single.remarks.question, 'Outra');
  });

  testWidgets('another language shows its texts, and the old ones are near', (
    tester,
  ) async {
    final phone = await openApp(tester, coins: _sixtyLine3);
    await consult(tester, 'O que devo ver no meu trabalho?');
    await save(tester, topics: ['Carreira'], notes: 'Uma nota');
    await reopen(tester, phone, languages: const [Locale('en', 'GB')]);
    await press(tester, find.text('Contents'));
    await press(tester, find.text('Journal'));
    await press(tester, find.text('O que devo ver no meu trabalho?'));
    expect(find.text('Career'), findsOneWidget);
    expect(find.text('Line 3 prevails'), findsOneWidget);
    expect(find.text('Medida'), findsNothing);

    final then = find.text('See the text as it was then');
    await tester.ensureVisible(then);
    await tester.pumpAndSettle();
    await tester.tap(then);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Medida'), findsOneWidget);
    expect(find.text('Prevalece a linha 3'), findsOneWidget);
    // The app itself goes on in English.
    expect(find.text('Your notes'), findsOneWidget);
    await press(tester, find.text('See the text as it is now'));
    expect(find.text('Line 3 prevails'), findsOneWidget);
    expect(find.text('Medida'), findsNothing);
  });

  testWidgets('a reading saved before its texts were written shows them now', (
    tester,
  ) async {
    // Up to version 0.4.0 most hexagrams had only the Chinese.
    final phone = await openApp(tester);
    final chinese =
        jsonDecode(File('../content/classic.json').readAsStringSync()) as Map;
    final journal = Journal.open('${phone.folder.path}/journal.db');
    journal.save(
      Consultation.old(
        reading: Reading([
          LineValue.youngYang,
          ...List.filled(5, LineValue.youngYin),
        ]),
        day: Day.parse('2026-12-20'),
      ),
      const Remarks(question: 'Volto?'),
      now: Moment(DateTime(2026, 12, 20, 12)),
      contentVersion: '0.4.0',
      language: 'pt-PT',
      texts: {
        'classic/24': jsonEncode((chinese['hexagrams'] as Map)['24']),
        for (final name in ['thunder', 'earth'])
          'trigram/$name': jsonEncode(
            ((jsonDecode(
                  File('../content/pt-PT/trigrams.json').readAsStringSync(),
                ) as Map)['trigrams']
                as Map)[name],
          ),
      },
    );
    journal.close();
    await openJournal(tester);
    await press(tester, find.text('Volto?'));
    expect(find.text('Regresso'), findsWidgets);
    expect(find.textContaining('ainda não tinha tradução'), findsNothing);
    await tester.ensureVisible(find.text('Ver o texto da altura'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver o texto da altura'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Regresso'), findsNothing);
    expect(find.textContaining('ainda não tinha tradução'), findsWidgets);
    expect(find.textContaining('反復其道'), findsOneWidget);
  });

  group('finding', () {
    Future<void> openThree(WidgetTester tester) async {
      final phone = await openApp(
        tester,
        coins: _sixtyLine3,
        now: DateTime(2026, 11, 30, 9),
      );
      await consult(tester, 'Mudar de casa?');
      await save(tester, topics: ['Casa'], notes: 'A decisão é minha');
      await reopen(
        tester,
        phone,
        coins: List.filled(6, LineValue.youngYang),
        now: DateTime(2026, 12, 9, 9),
      );
      await consult(tester, 'Que projeto?');
      await save(tester, topics: ['Carreira', 'Decisões']);
      await reopen(tester, phone, coins: List.filled(6, LineValue.oldYin));
      await consult(tester);
      await save(tester, notes: 'Sem mais');
      await openJournal(tester);
      await press(tester, find.text('Filtros'));
    }

    /// The names of the hexagrams in the list.
    List<String> rows() => [
      for (final name in find.byType(HexagramName).evaluate())
        find
            .descendant(
              of: find.byWidget(name.widget),
              matching: find.byType(RichText),
            )
            .evaluate()
            .map((text) => (text.widget as RichText).text.toPlainText())
            .single,
    ];

    testWidgets('by words, without minding accents', (tester) async {
      await openThree(tester);
      await goBack(tester);
      await press(tester, find.text('Diário'));
      expect(rows(), ['2, Entrega', '1, Vigor', '60, Medida']);
      expect(find.textContaining('Leituras encontradas'), findsNothing);
      expect(find.text('Sem pergunta escrita'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), 'DECISAO');
      await tester.pumpAndSettle();
      expect(rows(), ['60, Medida']);
      expect(find.text('Leituras encontradas: 1'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), 'nada disto');
      await tester.pumpAndSettle();
      expect(rows(), isEmpty);
      await press(tester, find.text('Limpar filtros'));
      expect(rows(), hasLength(3));
    });

    testWidgets('by topic, any of those chosen', (tester) async {
      await openThree(tester);
      await press(tester, find.text('Casa'));
      expect(rows(), ['60, Medida']);
      await press(tester, find.text('Decisões'));
      expect(rows(), ['1, Vigor', '60, Medida']);
      await press(tester, find.text('Limpar filtros'));
      expect(find.text('Leituras encontradas: 2'), findsNothing);
    });

    testWidgets('by the hexagram cast and by the transformed one', (
      tester,
    ) async {
      await openThree(tester);
      final any = find.text('Qualquer hexagrama');
      await press(tester, any.first);
      expect(find.byType(HexagramsScreen), findsOneWidget);
      await press(tester, find.text('1, Vigor'));
      expect(find.text('Leituras encontradas: 1'), findsOneWidget);
      expect(find.text('Que projeto?'), findsOneWidget);
      // The other way round: six old yin lines become the first hexagram.
      await press(tester, any);
      await press(tester, find.text('1, Vigor'));
      expect(find.text('Que projeto?'), findsNothing);
      await press(tester, find.text('1, Vigor').first);
      await press(tester, find.text('Qualquer hexagrama'));
      expect(find.text('Sem pergunta escrita'), findsOneWidget);
      expect(find.text('Leituras encontradas: 1'), findsOneWidget);
    });

    testWidgets('by date, both ends included', (tester) async {
      await openThree(tester);
      final any = find.text('Qualquer data');
      await press(tester, any.first);
      await press(tester, find.text('9'));
      expect(rows(), ['2, Entrega', '1, Vigor']);
      await press(tester, any.last);
      await press(tester, find.text('9'));
      expect(rows(), ['1, Vigor']);
    });
  });

  group('when the journal fails', () {
    testWidgets('a phone without a folder still gives readings', (
      tester,
    ) async {
      await openApp(tester, device: _NoFolder(), coins: _sixtyLine3);
      await consult(tester);
      expect(find.text('Prevalece a linha 3'), findsOneWidget);
      await press(tester, find.text('Guardar'));
      expect(find.textContaining('consulta do dia'), findsNothing);
      await tester.enterText(find.byType(EditableText).last, 'Uma nota');
      await press(tester, find.text('Guardar'));
      expect(find.textContaining('Não foi possível guardar'), findsOneWidget);
      expect(find.text('Uma nota'), findsOneWidget);
      await goBack(tester);
      await press(tester, find.text('Sair'));
      await goBack(tester);
      await press(tester, find.text('Deixar'));
      await openJournal(tester);
      expect(
        find.textContaining('Não foi possível abrir o diário'),
        findsOneWidget,
      );
    });

    testWidgets('saving works again once the phone does', (tester) async {
      final phone = FakeDevice();
      final file = File('${phone.folder.path}/journal.db')
        ..writeAsStringSync('This is not a journal. ' * 100);
      await openApp(tester, device: phone, coins: _sixtyLine3);
      await consult(tester);
      await press(tester, find.text('Guardar'));
      await press(tester, find.text('Guardar'));
      expect(find.textContaining('Não foi possível guardar'), findsOneWidget);
      expect(file.readAsStringSync(), startsWith('This is not a journal.'));
      file.deleteSync();
      await press(tester, find.text('Guardar'));
      expect(find.text('Guardada no diário.'), findsOneWidget);
      expect(inFile(phone), hasLength(1));
    });
  });
}
