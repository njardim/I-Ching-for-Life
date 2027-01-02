import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iching/language.dart';
import 'package:iching/widgets/hexagram.dart' show stableLines;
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

  /// The languages in which a screen reader says the words that [finder] has.
  Set<Locale?> localesOf(WidgetTester tester, Finder finder) {
    final locales = <Locale?>{};
    tester.widget<RichText>(finder).text.visitChildren((span) {
      if (span is TextSpan && span.text != null) locales.add(span.locale);
      return true;
    });
    return locales;
  }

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
    await goBack(tester);
    await goBack(tester);

    await press(tester, find.text('Definições'));
    await press(tester, find.text('James Legge, 1882'));
    await read(tester);
    expect(phone.saved['edition'], 'legge');
    await goBack(tester);
    await openNine();
    expect(judgement, findsOneWidget);
    // He names it too, and the page does not say again who he is.
    expect(find.text('9, Hsiâo Khû'), findsOneWidget);
    expect(text(ours['name']), findsNothing);
    expect(text('Legge'), findsNothing);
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
    expect(text('Legge'), findsNothing);
    expect(localesOf(tester, line3), {const Locale('en', 'GB')});

    await press(tester, find.text('Linhas do hexagrama'));
    expect(line3, findsNWidgets(2));
    await press(tester, find.text('Hexagrama transformado'));
    // In the title of the section and above the text in it.
    expect(find.text('61, Kung Fû'), findsNWidgets(2));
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
    expect(localesOf(tester, text(line3)), {const Locale('de', 'DE')});
    final name = find.byWidgetPredicate(
      (widget) =>
          widget is RichText &&
          widget.text.toPlainText() == 'Des Kleinen Zähmungskraft',
    );
    expect(localesOf(tester, name), {const Locale('de', 'DE')});
    expect(ourReading, findsNothing);
    await press(tester, find.text('Hexagrama transformado'));
    expect(find.text('61, Innere Wahrheit'), findsOneWidget);
    expect(find.text('Innere Wahrheit'), findsOneWidget);
  });

  testWidgets('the names of all the hexagrams and trigrams are his', (
    tester,
  ) async {
    await openApp(
      tester,
      device: FakeDevice({'welcomed': true, 'edition': 'wilhelm'}),
      size: const Size(390, 6000),
    );
    final names = _hexagram('wilhelm/de-DE.json')['hexagrams']! as Map;
    await press(tester, find.text('Índice'));
    await press(tester, find.text('Os 64 hexagramas'));
    for (final MapEntry(key: number, :value) in names.entries) {
      final name = (value as Map<String, Object?>)['name'];
      expect(find.text('$number, $name'), findsOneWidget);
    }

    await press(tester, find.text('9, Des Kleinen Zähmungskraft'));
    await press(tester, find.text('Trigramas'));
    expect(find.text('Em cima: Das Sanfte'), findsOneWidget);
    expect(find.text('Wind, Holz; eindringend'), findsOneWidget);
    expect(find.text('Em baixo: Das Schöpferische'), findsOneWidget);
    final trigrams =
        _hexagram('pt-PT/trigrams.json')['trigrams']! as Map<String, Object?>;
    final wind = trigrams['wind']! as Map<String, Object?>;
    final above = '${wind['upper']}'.split(':').first;
    expect(text(above), findsNothing);
    await goBack(tester);
    await goBack(tester);

    // Learn teaches the trigrams in our words, with any translation.
    await press(tester, find.text('Aprender'));
    await press(tester, find.text('Os oito trigramas'));
    expect(find.text('${wind['name']}'), findsOneWidget);
    expect(text(above), findsOneWidget);
    expect(text('Das Sanfte'), findsNothing);
  });

  for (final (edition, name, trigram, times) in const [
    // Legge leaves the names in Chinese: there is no other spelling to show.
    // So the number is beside the name, and the one character of 57 is over it
    // and beside both trigrams. The section and the heading have the name.
    ('legge', '57, Sun', '巽', 3),
    ('wilhelm', '57, Sun', '巽 Sun', 2),
  ]) {
    testWidgets('no spelling of ours is beside the names of $edition', (
      tester,
    ) async {
      await openApp(
        tester,
        device: FakeDevice({'welcomed': true, 'edition': edition}),
        size: const Size(390, 3000),
        coins: stableLines(Hexagram.byNumber(57)),
      );
      await consult(tester);
      await press(tester, find.text('Hexagrama lançado'));
      await press(tester, find.text('Trigramas'));
      expect(find.text(name), findsNWidgets(edition == 'legge' ? 2 : 1));
      expect(find.text(trigram, findRichText: true), findsNWidgets(times));
      expect(text('Xùn'), findsNothing);
    });
  }

  for (final edition in const ['legge', 'wilhelm']) {
    testWidgets('the longest names of $edition fit a small phone at 200%', (
      tester,
    ) async {
      await openApp(
        tester,
        device: FakeDevice({'welcomed': true, 'edition': edition}),
        size: const Size(320, 568),
        textScale: 2,
        // From 52, with the same trigram twice, to 3.
        coins: const [
          LineValue.oldYin,
          LineValue.youngYin,
          LineValue.oldYang,
          LineValue.youngYin,
          LineValue.oldYin,
          LineValue.oldYang,
        ],
      );
      await press(tester, find.text('Índice'));
      await press(tester, find.text('Os 64 hexagramas'));
      for (var i = 0; i < 12; i++) {
        expectWhole(tester, 'the list');
        await tester.drag(find.byType(Scrollable).last, const Offset(0, -500));
        await tester.pumpAndSettle();
      }
      await goBack(tester);
      await goBack(tester);

      await consult(tester);
      for (final section in ['Hexagrama transformado', 'Trigramas']) {
        await press(tester, find.text(section));
        expectWhole(tester, section);
      }
      expect(tester.takeException(), isNull);
    });
  }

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
      expect(localesOf(tester, line), {locale});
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
    expect(find.text('1, Khien'), findsNWidgets(2));
    expect(text('_'), findsNothing);
    await press(tester, find.text('Partilhar'));
    await press(tester, find.text('Texto'));
    await press(tester, find.text('Partilhar').last);
    expect(phone.shared.single, startsWith('1, Khien (乾)\n'));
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
    expect(find.text('9, Hsiâo Khû'), findsNWidgets(2));
    // Here the user has another translation now, so the page says whose it is.
    expect(text('James Legge, 1882'), findsOneWidget);
    await press(tester, find.text('Ver o texto atual'));
    expect(text('James Legge, 1882'), findsNothing);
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
    const off = Edition('legge', ContentStatus.released, [
      'en-GB',
    ], isOn: false);
    expect(visibleEditions([off], preview: false), isEmpty);
    expect(visibleEditions([off], preview: true), isEmpty);
    expect(chooseEdition([], 'legge'), isNull);
    expect(chooseEdition([ready], 'legge'), ready);
    expect(chooseEdition([ready], null), isNull);
  });
}
