import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iching/language.dart';
import 'package:iching_content/iching_content.dart';
import 'package:iching_core/iching_core.dart';

import 'support.dart';

/// Hexagram 9 with line 3 changing, which gives hexagram 61.
const _nineLine3 = [
  LineValue.youngYang,
  LineValue.youngYang,
  LineValue.oldYang,
  LineValue.youngYin,
  LineValue.youngYang,
  LineValue.youngYang,
];

/// Legge in the settings, as it is saved.
const _legge = {'welcomed': true, 'edition': 'legge'};

Map<String, Object?> _hexagram(String path) =>
    jsonDecode(File('../content/$path').readAsStringSync())
        as Map<String, Object?>;

void main() {
  setUpAll(loadFonts);

  final ours = _hexagram('pt-PT/hexagrams/09.json');
  final legge =
      (_hexagram('legge/en-GB.json')['hexagrams']! as Map)['9']
          as Map<String, Object?>;
  Finder text(Object? words) =>
      find.textContaining('$words', findRichText: true);
  final ourJudgement = text(ours['judgement']);
  final ourReading = text((ours['reading']! as List).first['text']);
  final ourEssence = text((ours['essence']! as Map)['text']);
  // What follows the name, which has letters of two kinds.
  final judgement = text('indicates that (under its conditions)');
  final line3 = text((legge['lines']! as List)[2]);
  final note = text('Tradução de James Legge, publicada em 1882');

  /// Waits for the files of the texts, which are read outside the clock.
  Future<void> read(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> consult(WidgetTester tester) async {
    await press(tester, find.text('Começar'));
    await throwAll(tester);
    await press(tester, find.text('Ler'));
  }

  testWidgets('ours until the user chooses another, and back', (tester) async {
    final phone = await openApp(tester, size: const Size(390, 3000));
    Future<void> openNine() async {
      await press(tester, find.text('Os 64 hexagramas'));
      await press(tester, find.textContaining(RegExp('^9, ')));
    }

    await press(tester, find.text('Índice'));
    await openNine();
    expect(ourJudgement, findsOneWidget);
    expect(ourEssence, findsOneWidget);
    expect(ourReading, findsOneWidget);
    expect(judgement, findsNothing);
    expect(note, findsNothing);
    await goBack(tester);
    await goBack(tester);

    await press(tester, find.text('Definições'));
    await press(tester, find.text('James Legge, 1882'));
    await read(tester);
    expect(phone.saved['edition'], 'legge');
    await goBack(tester);
    await openNine();
    expect(judgement, findsOneWidget);
    expect(note, findsOneWidget);
    expect(text('Legge: Hsiâo Khû'), findsOneWidget);
    // Our interpretation explains our rendering, and not his.
    expect(ourJudgement, findsNothing);
    expect(ourEssence, findsNothing);
    expect(ourReading, findsNothing);
    expect(find.text('Interpretação'), findsNothing);
    expect(find.text('Três perguntas para pensar'), findsOneWidget);
    await press(tester, find.text('Ver o original chinês').first);
    expect(text('密雲不雨'), findsOneWidget);
    await goBack(tester);
    await goBack(tester);

    await press(tester, find.text('Definições'));
    await press(tester, find.text('O nosso'));
    await read(tester);
    expect(phone.saved['edition'], isNull);
    await goBack(tester);
    await openNine();
    expect(ourJudgement, findsOneWidget);
    expect(ourReading, findsOneWidget);
  });

  testWidgets('a reading in his words, and a screen reader says them in '
      'English', (tester) async {
    await openApp(
      tester,
      device: FakeDevice(_legge),
      size: const Size(390, 3000),
      coins: _nineLine3,
    );
    await consult(tester);
    expect(find.text('Prevalece a linha 3'), findsOneWidget);
    expect(line3, findsOneWidget);
    expect(note, findsOneWidget);
    final locales = <Locale?>{};
    tester.widget<RichText>(line3).text.visitChildren((span) {
      if (span is TextSpan && span.text != null) locales.add(span.locale);
      return true;
    });
    expect(locales, {const Locale('en', 'GB')});

    await press(tester, find.text('Linhas mutáveis'));
    expect(line3, findsNWidgets(2));
    await press(tester, find.text('Hexagrama transformado'));
    expect(text('Legge: Kung Fû'), findsOneWidget);
    final essence = ((ours['lines']! as List)[2] as Map)['essence'] as Map;
    expect(text(essence['text']), findsNothing);
  });

  testWidgets('Wilhelm in his German, verse by verse, said in German', (
    tester,
  ) async {
    final wilhelm =
        (_hexagram('wilhelm/de-DE.json')['hexagrams']! as Map)['9']
            as Map<String, Object?>;
    final line3 = (wilhelm['lines']! as List)[2] as String;
    final phone = await openApp(
      tester,
      size: const Size(390, 3000),
      coins: _nineLine3,
    );
    await press(tester, find.text('Índice'));
    await press(tester, find.text('Definições'));
    await press(tester, find.text('Richard Wilhelm, 1924'));
    await read(tester);
    expect(phone.saved['edition'], 'wilhelm');
    await goBack(tester);
    await goBack(tester);

    await consult(tester);
    expect(line3, startsWith('Neun auf drittem Platz bedeutet:\n'));
    expect(text(line3), findsOneWidget);
    expect(text('Tradução de Richard Wilhelm, publicada em 1924'), findsOne);
    expect(text('Wilhelm: Des Kleinen Zähmungskraft'), findsOneWidget);
    final locales = <Locale?>{};
    tester.widget<RichText>(text(line3)).text.visitChildren((span) {
      if (span is TextSpan && span.text != null) locales.add(span.locale);
      return true;
    });
    expect(locales, {const Locale('de', 'DE')});
    expect(ourReading, findsNothing);
    await press(tester, find.text('Hexagrama transformado'));
    expect(text('Wilhelm: Innere Wahrheit'), findsOneWidget);
  });

  testWidgets('one page compares the translations, each in its language', (
    tester,
  ) async {
    await openApp(
      tester,
      device: FakeDevice({'welcomed': true, 'edition': 'legge'}),
      size: const Size(390, 3600),
    );
    await press(tester, find.text('Índice'));
    await press(tester, find.text('Definições'));
    await press(tester, find.text('Comparar as traduções'));
    expect(find.text('As traduções'), findsOneWidget);
    // Ours too, though the texts in use are those of Legge.
    for (final (words, locale) in const [
      ('Reto, quadrado e grande. Sem treino', null),
      ('being straight, square, and great', Locale('en', 'GB')),
      ('Ohne Absicht bleibt doch', Locale('de', 'DE')),
    ]) {
      final line = find.textContaining(words, findRichText: true);
      expect(line, findsOneWidget);
      final locales = <Locale?>{};
      tester.widget<RichText>(line).text.visitChildren((span) {
        if (span is TextSpan && span.text != null) locales.add(span.locale);
        return true;
      });
      expect(locales, {locale});
    }
    expect(find.textContaining('習无不利', findRichText: true), findsOneWidget);

    await goBack(tester);
    await goBack(tester);
    await press(tester, find.text('Aprender'));
    await press(tester, find.text('Comparar as traduções'));
    expect(find.text('Qual escolher'), findsOneWidget);
  });

  testWidgets('what is shared says whose words they are', (tester) async {
    final phone = await openApp(
      tester,
      device: FakeDevice(_legge),
      coins: _nineLine3,
    );
    await consult(tester);
    await press(tester, find.text('Partilhar'));
    expect(find.text('James Legge, 1882'), findsOneWidget);
    await press(tester, find.text('Texto'));
    await press(tester, find.text('Partilhar').last);
    final shared = phone.shared.single as String;
    expect(
      shared,
      contains(
        'Prevalece a linha 3\n${(legge['lines']! as List)[2]}'
        '\n\nJames Legge, 1882\n\n',
      ),
    );
  });

  testWidgets('the marks of the letters are never seen nor shared', (
    tester,
  ) async {
    final phone = await openApp(
      tester,
      device: FakeDevice(_legge),
      coins: List.filled(6, LineValue.youngYang),
    );
    await consult(tester);
    expect(text('Khien (represents) what is great'), findsOneWidget);
    expect(text('_'), findsNothing);
    await press(tester, find.text('Partilhar'));
    await press(tester, find.text('Texto'));
    await press(tester, find.text('Partilhar').last);
    expect(phone.shared.single, contains('\nKhien (represents)'));
  });

  testWidgets('a saved reading keeps the words that were read', (tester) async {
    final phone = await openApp(
      tester,
      device: FakeDevice(_legge),
      size: const Size(390, 3000),
      coins: _nineLine3,
    );
    await consult(tester);
    await press(tester, find.text('Guardar'));
    await press(tester, find.text('Guardar'));
    expect(line3, findsOneWidget);
    expect(find.text('Ver o texto da altura'), findsNothing);

    phone.saved['edition'] = null;
    await tester.pumpWidget(const SizedBox());
    await openApp(tester, device: phone, size: const Size(390, 3000));
    await press(tester, find.text('Índice'));
    await press(tester, find.text('Diário'));
    await press(tester, find.textContaining(RegExp('^9, ')).first);
    expect(line3, findsNothing);
    await press(tester, find.text('Ver o texto da altura'));
    await read(tester);
    expect(line3, findsOneWidget);
    expect(note, findsOneWidget);
    await press(tester, find.text('Ver o texto atual'));
    expect(line3, findsNothing);
  });

  testWidgets('an edition that is gone gives our texts', (tester) async {
    await openApp(
      tester,
      device: FakeDevice({'welcomed': true, 'edition': 'baynes'}),
      coins: _nineLine3,
    );
    await consult(tester);
    expect(text(((ours['lines']! as List)[2] as Map)['rendering']), findsOne);
  });

  test('users see an edition only when it is released', () {
    const draft = Edition('legge', ContentStatus.draft, ['en-GB']);
    const ready = Edition('legge', ContentStatus.released, ['en-GB']);
    expect(visibleEditions([draft], preview: false), isEmpty);
    expect(visibleEditions([draft], preview: true), [draft]);
    expect(visibleEditions([ready], preview: false), [ready]);
    expect(chooseEdition([], 'legge'), isNull);
    expect(chooseEdition([ready], 'legge'), ready);
    expect(chooseEdition([ready], null), isNull);
  });
}
