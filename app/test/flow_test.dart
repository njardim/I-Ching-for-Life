import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iching/device.dart';
import 'package:iching/screens/cast_real.dart';
import 'package:iching/screens/cast_virtual.dart';
import 'package:iching/screens/hexagrams.dart';
import 'package:iching/theme.dart';
import 'package:iching/widgets/coin_table.dart';
import 'package:iching/widgets/controls.dart';
import 'package:iching/widgets/hexagram.dart';
import 'package:iching/widgets/passage.dart';
import 'package:iching_core/iching_core.dart';

import 'support.dart';

/// Fails the test when anything tries to open a connection.
class _NoNetwork extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      fail('The app tried to use the network');
}

const _sixtyLine3 = [
  LineValue.youngYang,
  LineValue.youngYang,
  LineValue.oldYin,
  LineValue.youngYin,
  LineValue.youngYang,
  LineValue.youngYin,
];

void main() {
  setUpAll(loadFonts);

  testWidgets('a whole consultation, without network', (tester) async {
    HttpOverrides.global = _NoNetwork();
    addTearDown(() => HttpOverrides.global = null);
    final phone = await openApp(tester, coins: _sixtyLine3);
    const question = 'O que devo ver no meu trabalho?';
    await tester.enterText(find.byType(EditableText), question);
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();
    expect(find.text('Ler'), findsNothing);

    await throwAll(tester);
    expect(phone.played.where((sound) => sound == Sound.coins), hasLength(6));
    expect(phone.played.where((sound) => sound == Sound.brush), hasLength(6));

    await tester.tap(find.text('Ler'));
    await tester.pumpAndSettle();
    expect(find.text(question), findsOneWidget);
    expect(find.text('Medida'), findsOneWidget);
    expect(find.text('Prevalece a linha 3'), findsOneWidget);
    expect(find.textContaining('不節若'), findsNothing);
    await tester.tap(find.text('Ver o original chinês'));
    await tester.pumpAndSettle();
    expect(find.textContaining('不節若'), findsOneWidget);

    // Leaving asks once, and then nothing of the question is left.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deixar'));
    await tester.pumpAndSettle();
    expect(find.text('Qual é a sua pergunta?'), findsOneWidget);
    expect(find.text(question), findsNothing);
    expect(phone.saved, {'welcomed': true}, reason: 'nothing else is written');
  });

  testWidgets('the figure opens its hexagram and the reading waits', (
    tester,
  ) async {
    await openApp(tester, coins: _sixtyLine3);
    const question = 'O que devo ver no meu trabalho?';
    await tester.enterText(find.byType(EditableText), question);
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();
    await throwAll(tester);
    await tester.tap(find.text('Ler'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver o original chinês'));
    await tester.pumpAndSettle();

    // By the figure, and by the words, which a screen reader can reach.
    expect(find.text('Leitura'), findsOneWidget);
    final place = tester.getRect(_figure);
    final name = tester.getRect(find.text('Medida').first);
    for (final way in [_figure, find.text('Ver este hexagrama')]) {
      await tester.tap(way);
      await tester.pumpAndSettle();
      expect(find.byType(HexagramScreen), findsOneWidget);
      // Another page, which says so, with the hexagram at the same place.
      expect(find.text('Hexagrama'), findsOneWidget);
      expect(find.text('Leitura'), findsNothing);
      // In the middle, away from the arrow.
      expect(tester.getCenter(find.text('Hexagrama')).dx, closeTo(195, .5));
      expect(tester.getRect(_figure), place);
      expect(tester.getRect(find.text('Medida').first), name);
      expect(find.text(question), findsNothing);
      // Here the lines are stable, and there is nothing more to open.
      expect(
        tester.widget<HexagramFigure>(_figure).lines.any((l) => l.isChanging),
        isFalse,
      );
      expect(find.text('Ver este hexagrama'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(question), findsOneWidget);
      expect(find.text('Prevalece a linha 3'), findsOneWidget);
      expect(find.textContaining('不節若'), findsOneWidget);
    }
  });

  testWidgets('the coins of the first page begin too', (tester) async {
    await openApp(tester);
    await tester.tap(find.byType(CoinTable));
    await tester.pumpAndSettle();
    expect(find.byType(VirtualCastScreen), findsOneWidget);
    await goBack(tester);
    await press(tester, find.text('As minhas moedas'));
    await tester.tap(find.byType(CoinTable));
    await tester.pumpAndSettle();
    expect(find.byType(RealCastScreen), findsOneWidget);
  });

  testWidgets('after the sixth throw the coins open the reading', (
    tester,
  ) async {
    final phone = await openApp(tester, coins: _sixtyLine3);
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byType(CoinTable));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byType(CoinTable));
    await tester.pump(const Duration(milliseconds: 900));
    // Not before the last line is there to be seen.
    await tester.tap(find.byType(CoinTable));
    await tester.pumpAndSettle();
    expect(find.text('Ler'), findsOneWidget);
    // Shaking throws, and there is nothing left to throw.
    phone.shaker.add(null);
    await tester.pumpAndSettle();
    expect(find.text('Ler'), findsOneWidget);
    await tester.tap(find.byType(CoinTable));
    await tester.pumpAndSettle();
    expect(find.text('Prevalece a linha 3'), findsOneWidget);
  });

  group('the lines say which change and which prevails', () {
    Future<void> open(WidgetTester tester, List<LineValue> lines) async {
      await openApp(tester, coins: lines);
      await tester.tap(find.text('Começar'));
      await tester.pumpAndSettle();
      await throwAll(tester);
      await press(tester, find.text('Ler'));
      await press(tester, find.text('Linhas do hexagrama'));
    }

    const yang = LineValue.youngYang, yin = LineValue.youngYin;
    const oldYang = LineValue.oldYang, oldYin = LineValue.oldYin;
    Finder passage(String place) => find.byWidgetPredicate(
      (widget) => widget is PassageText && widget.place == place,
    );

    /// The lines of the list, from the top, as their titles name them.
    List<String> titles(WidgetTester tester) => [
      for (final section in tester.widgetList<FoldingSection>(
        find.byWidgetPredicate((w) => w is FoldingSection && w.small),
      ))
        section.title,
    ];

    testWidgets('with one, it is the one', (tester) async {
      await open(tester, _sixtyLine3);
      expect(titles(tester), [
        'Linha 1',
        'Linha 2',
        'Linha 3, muda e prevalece',
        'Linha 4',
        'Linha 5',
        'Linha 6',
      ]);
      expect(find.text('a mudar: 3'), findsOneWidget);
      expect(passage('60.3'), findsNWidgets(2));
    });

    testWidgets('with two and three', (tester) async {
      await open(tester, [yang, yin, oldYang, yin, oldYang, yin]);
      expect(titles(tester), [
        'Linha 1',
        'Linha 2',
        'Linha 3, muda',
        'Linha 4',
        'Linha 5, muda e prevalece',
        'Linha 6',
      ]);
      expect(find.text('a mudar: 3 e 5'), findsOneWidget);

      // The one that prevails is open, and the others wait for the reader.
      expect(passage('63.5'), findsNWidgets(2));
      for (final line in [1, 2, 3, 4, 6]) {
        expect(passage('63.$line'), findsNothing);
      }
      for (final (title, place) in [
        ('Linha 3, muda', '63.3'),
        ('Linha 4', '63.4'),
      ]) {
        await press(tester, find.text(title));
        expect(passage(place), findsOneWidget);
        await press(tester, find.text(title));
        expect(passage(place), findsNothing);
      }
      await tester.pumpWidget(const SizedBox());
      await open(tester, [oldYang, yin, oldYang, yin, oldYang, yin]);
      expect(titles(tester), [
        'Linha 1, muda',
        'Linha 2',
        'Linha 3, muda e prevalece',
        'Linha 4',
        'Linha 5, muda',
        'Linha 6',
      ]);
    });

    testWidgets('with four or five it is one that does not change', (
      tester,
    ) async {
      await open(tester, [oldYang, yin, oldYang, oldYin, oldYang, yin]);
      expect(titles(tester), [
        'Linha 1, muda',
        'Linha 2',
        'Linha 3, muda',
        'Linha 4, muda',
        'Linha 5, muda',
        'Linha 6, prevalece',
      ]);
      expect(passage('63.6'), findsNWidgets(2));
      // Red for a line that changes and for the one that prevails.
      Color? colour(String text) {
        final Text(:style, :textSpan) = tester.widget(find.text(text));
        return (style ?? textSpan?.style)?.color;
      }

      final ink = Ink.of(tester.element(find.text('Linha 2')));
      expect(colour('Linha 5, muda'), ink.red);
      expect(colour('Linha 6, prevalece'), ink.red);
      expect(colour('Linha 2'), ink.soft);
      await tester.pumpWidget(const SizedBox());
      await open(tester, [oldYang, yin, oldYang, oldYin, oldYang, oldYin]);
      expect(titles(tester)[1], 'Linha 2, prevalece');
      expect(passage('63.2'), findsNWidgets(2));
    });

    testWidgets('with six it is the text of all of them', (tester) async {
      await open(tester, List.filled(6, oldYang));
      expect(titles(tester), [
        for (var line = 1; line <= 6; line++) 'Linha $line, muda',
        'As seis linhas',
      ]);
      expect(passage('1.all'), findsNWidgets(2));
      for (var line = 1; line <= 6; line++) {
        expect(passage('1.$line'), findsNothing);
      }
    });

    testWidgets('with none they can still be read', (tester) async {
      await open(tester, [yang, yin, yang, yin, yang, yin]);
      expect(titles(tester), [
        for (var line = 1; line <= 6; line++) 'Linha $line',
      ]);
      expect(find.textContaining('Nenhuma linha muda.'), findsOneWidget);
      expect(find.textContaining('a mudar'), findsNothing);
      await press(tester, find.text('Linha 1'));
      expect(passage('63.1'), findsOneWidget);
    });
  });

  testWidgets('the same rule divides the parts of a page, with room below', (
    tester,
  ) async {
    /// One above the sections, one above the questions and, where there is
    /// something to do with the page, one above the first [action].
    void hasRules({String? action}) {
      final rules = find.byType(Rule);
      expect(rules, findsNWidgets(action == null ? 2 : 3));
      final seeds = tester.widgetList<Rule>(rules).map((rule) => rule.seed);
      expect(seeds.toSet(), hasLength(1));
      final sections = find.byType(FoldingSection);
      double top(Finder finder) => tester.getTopLeft(finder).dy;
      expect(top(rules.first), lessThan(top(sections.first)));
      expect(top(rules.at(1)), greaterThan(top(sections.last)));
      // A line of text is left empty between a rule and what follows.
      for (final (index, words) in [
        (1, 'Três perguntas para pensar'),
        if (action != null) (2, action),
      ]) {
        expect(
          top(find.text(words)) - tester.getBottomLeft(rules.at(index)).dy,
          inInclusiveRange(24, 32),
          reason: words,
        );
      }
    }

    await openApp(tester, coins: _sixtyLine3);
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();
    await throwAll(tester);
    await press(tester, find.text('Ler'));
    hasRules(action: 'Partilhar');
    await press(tester, find.text('Ver este hexagrama'));
    hasRules();
    await goBack(tester);
    await press(tester, find.text('Guardar'));
    await press(tester, find.text('Guardar'));
    expect(find.text('Editar pergunta, temas e notas'), findsOneWidget);
    hasRules(action: 'Partilhar');
  });

  testWidgets('each throw is decided at the tap, before it is shown', (
    tester,
  ) async {
    late VirtualCasting casting;
    await openApp(tester, newCasting: () => casting = scripted(_sixtyLine3));
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CoinTable));
    await tester.pump();
    expect(casting.throws, hasLength(1));
    expect(tester.widget<HexagramFigure>(_figure).lines, isEmpty);

    // Impatient taps while the coins fly decide nothing.
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byType(CoinTable));
    await tester.pump(const Duration(milliseconds: 200));
    expect(casting.throws, hasLength(1));
    await tester.pumpAndSettle();
    expect(tester.widget<HexagramFigure>(_figure).lines, hasLength(1));
  });

  testWidgets('the last line stays while the next coins fly', (tester) async {
    await openApp(tester, coins: _sixtyLine3);
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CoinTable));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CoinTable));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      final figure = tester.widget<HexagramFigure>(_figure);
      expect(figure.lines, hasLength(1));
      expect(figure.reveal!.value, 1, reason: 'the first line is all there');
    }
    // Then the second line is brushed from nothing.
    for (var i = 0; i < 20; i++) {
      if (tester.widget<HexagramFigure>(_figure).lines.length > 1) break;
      await tester.pump(const Duration(milliseconds: 20));
    }
    final figure = tester.widget<HexagramFigure>(_figure);
    expect(figure.lines, hasLength(2));
    expect(figure.reveal!.value, lessThan(.1));
    await tester.pumpAndSettle();
  });

  for (final language in const ['pt', 'en']) {
    for (final (width, scale) in const [
      (320.0, 1.0),
      (360.0, 1.0),
      (390.0, 1.0),
      (412.0, 1.0),
      (390.0, 1.3),
      (360.0, 2.0),
    ]) {
      testWidgets('nothing moves but the coins: $language, $width, x$scale', (
        tester,
      ) async {
        final phone = await openApp(
          tester,
          size: Size(width, 844),
          languages: [Locale(language)],
          textScale: scale,
          // All four kinds of line, whose words differ in length.
          coins: const [
            LineValue.youngYin,
            LineValue.oldYin,
            LineValue.youngYang,
            LineValue.oldYang,
            LineValue.youngYin,
            LineValue.oldYang,
          ],
        );
        final begin = find.text(language == 'pt' ? 'Começar' : 'Begin');
        await tester.ensureVisible(begin);
        await tester.pumpAndSettle();
        await tester.tap(begin);
        await tester.pumpAndSettle();
        (Rect, Rect) places() =>
            (tester.getRect(_figure), tester.getRect(find.byType(CoinTable)));
        final before = places();
        for (var i = 0; i < 6; i++) {
          phone.shaker.add(null);
          for (var t = 0; t < 24; t++) {
            await tester.pump(const Duration(milliseconds: 100));
            expect(places(), before, reason: 'throw ${i + 1}');
          }
        }
        expect(find.text(language == 'pt' ? 'Ler' : 'Read'), findsOneWidget);
      });
    }
  }

  testWidgets('shaking throws, unless it is turned off', (tester) async {
    final phone = await openApp(tester, coins: _sixtyLine3);
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();
    phone.shaker.add(null);
    await tester.pumpAndSettle();
    expect(tester.widget<HexagramFigure>(_figure).lines, hasLength(1));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    // With the question "leave?" open, a shake does nothing.
    phone.shaker.add(null);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuar a lançar'));
    await tester.pumpAndSettle();
    expect(tester.widget<HexagramFigure>(_figure).lines, hasLength(1));
  });

  testWidgets('with shaking off nobody listens to the sensor', (tester) async {
    final phone = await openApp(
      tester,
      device: FakeDevice({'welcomed': true, 'shake': false}),
    );
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();
    expect(phone.shaker.hasListener, isFalse);
    expect(find.text('Também pode agitar o telemóvel.'), findsNothing);
  });

  testWidgets('with sound and touch off the phone keeps quiet', (tester) async {
    final touches = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method.startsWith('Haptic')) touches.add(call);
        return null;
      },
    );
    final phone = await openApp(
      tester,
      device: FakeDevice({'welcomed': true, 'sound': false, 'touch': false}),
    );
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();
    await throwAll(tester);
    expect(phone.played, isEmpty);
    expect(touches, isEmpty);
  });

  for (final (system, asked) in const [
    ('Android', FakeAccessibilityFeatures(disableAnimations: true)),
    ('iOS', FakeAccessibilityFeatures(reduceMotion: true)),
  ]) {
    testWidgets('with less motion on $system the result is there at once', (
      tester,
    ) async {
      await openApp(tester, coins: _sixtyLine3);
      tester.platformDispatcher.accessibilityFeaturesTestValue = asked;
      await tester.tap(find.text('Começar'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CoinTable));
      await tester.pump();
      await tester.pump();
      expect(tester.widget<HexagramFigure>(_figure).lines, hasLength(1));
      expect(tester.hasRunningAnimations, isFalse);
    });
  }

  testWidgets('a finger from the edge goes back on an iPhone', (tester) async {
    await openApp(tester);
    Future<void> swipe(Offset by) async {
      await tester.dragFrom(const Offset(4, 400), by);
      await tester.pumpAndSettle();
    }

    final question = find.text('Qual é a sua pergunta?');
    await swipe(const Offset(200, 0));
    expect(question, findsOneWidget, reason: 'nowhere to go back to');
    await tester.tap(find.text('Índice'));
    await tester.pumpAndSettle();
    await swipe(const Offset(30, 0));
    expect(question, findsNothing, reason: 'too short to be meant');
    await swipe(const Offset(200, 0));
    expect(question, findsOneWidget);

    // It asks before a cast is lost, as the arrow does.
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CoinTable));
    await tester.pumpAndSettle();
    await swipe(const Offset(200, 0));
    expect(find.text('Deixar este lançamento?'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('real coins give the reading that they show', (tester) async {
    await openApp(
      tester,
      device: FakeDevice({'welcomed': true, 'realCoins': true}),
    );
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();
    await enterRealCoins(tester, const [
      '223',
      '322',
      '222',
      '233',
      '232',
      '332',
    ]);
    await tester.tap(find.text('Ler'));
    await tester.pumpAndSettle();
    expect(find.text('Prevalece a linha 3'), findsOneWidget);
    // Not an old reading, so no date is shown.
    expect(find.textContaining('Leitura de'), findsNothing);
  });

  testWidgets('whichever coin came first, leaving asks', (tester) async {
    await openApp(
      tester,
      device: FakeDevice({'welcomed': true, 'realCoins': true}),
    );
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Moeda por indicar').last);
    await tester.pumpAndSettle();
    await goBack(tester);
    expect(find.text('Deixar este lançamento?'), findsOneWidget);
  });

  testWidgets('an old reading can go back to January 1900', (tester) async {
    await openApp(
      tester,
      device: FakeDevice({'welcomed': true, 'realCoins': true}),
      size: const Size(390, 1500),
      now: DateTime(1901, 2, 3),
    );
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();
    await press(tester, find.text('É uma leitura antiga'));
    await press(tester, find.text('1900'));
    expect(find.text('fevereiro 1900'), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      await press(tester, find.bySemanticsLabel('Mês anterior'));
      expect(find.text('janeiro 1900'), findsOneWidget);
    }
    await press(tester, find.text('1'));
    expect(find.text('Data da leitura: 1 de janeiro de 1900'), findsOneWidget);
  });

  testWidgets('an old reading starts on today and never goes past it', (
    tester,
  ) async {
    await openApp(
      tester,
      device: FakeDevice({'welcomed': true, 'realCoins': true}),
      size: const Size(390, 1500),
      now: DateTime(2026, 12, 27, 23, 59),
    );
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('É uma leitura antiga'));
    await tester.pumpAndSettle();
    expect(
      find.text('Data da leitura: 27 de dezembro de 2026'),
      findsOneWidget,
    );

    await tester.tap(find.text('28'), warnIfMissed: false);
    await tester.tap(find.bySemanticsLabel('Mês seguinte'));
    await tester.pumpAndSettle();
    expect(find.text('dezembro 2026'), findsOneWidget);
    expect(
      find.text('Data da leitura: 27 de dezembro de 2026'),
      findsOneWidget,
    );

    await tester.tap(find.text('2016'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Mês anterior'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('30'));
    await tester.pumpAndSettle();
    await enterRealCoins(tester, List.filled(6, '222'));
    await tester.tap(find.text('Ler'));
    await tester.pumpAndSettle();
    expect(find.text('Leitura de 30 de novembro de 2016'), findsOneWidget);
    expect(find.text('Prevalece o juízo'), findsOneWidget);
    expect(find.text('E o texto das seis linhas'), findsOneWidget);
  });
}

final Finder _figure = find.byType(HexagramFigure);
