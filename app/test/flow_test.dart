import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iching/device.dart';
import 'package:iching/screens/hexagrams.dart';
import 'package:iching/widgets/coin_table.dart';
import 'package:iching/widgets/hexagram.dart';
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

  Future<void> throwAll(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.byType(CoinTable));
      await tester.pumpAndSettle();
    }
  }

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
    for (final way in [_figure, find.text('Ver este hexagrama')]) {
      await tester.tap(way);
      await tester.pumpAndSettle();
      expect(find.byType(HexagramScreen), findsOneWidget);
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

  testWidgets('with reduced motion the result is there at once', (
    tester,
  ) async {
    await openApp(tester, coins: _sixtyLine3);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CoinTable));
    await tester.pump();
    await tester.pump();
    expect(tester.widget<HexagramFigure>(_figure).lines, hasLength(1));
    expect(tester.hasRunningAnimations, isFalse);
  });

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
    await _enterRealCoins(tester, const [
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
    await _enterRealCoins(tester, List.filled(6, '222'));
    await tester.tap(find.text('Ler'));
    await tester.pumpAndSettle();
    expect(find.text('Leitura de 30 de novembro de 2016'), findsOneWidget);
    expect(find.text('Prevalece o juízo'), findsOneWidget);
    expect(find.text('E o texto das seis linhas'), findsOneWidget);
  });

  testWidgets('a hexagram without translation says so and shows the Chinese', (
    tester,
  ) async {
    await openApp(
      tester,
      coins: [LineValue.youngYang, ...List.filled(5, LineValue.youngYin)],
    );
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();
    await throwAll(tester);
    await tester.tap(find.text('Ler'));
    await tester.pumpAndSettle();
    expect(find.text('24, Fù'), findsWidgets);
    expect(find.textContaining('ainda não tem tradução'), findsOneWidget);
    expect(find.textContaining('反復其道'), findsOneWidget);
  });
}

final Finder _figure = find.byType(HexagramFigure);

/// Turns the coins on the screen until each line shows [lines]: 2 is reached
/// with one tap and 3 with two.
Future<void> _enterRealCoins(WidgetTester tester, List<String> lines) async {
  for (final (index, line) in lines.indexed) {
    for (final face in line.split('')) {
      await tester.tap(find.bySemanticsLabel('Moeda por indicar').first);
      await tester.pumpAndSettle();
      if (face == '3') {
        await tester.tap(
          find.bySemanticsLabel('Face com caracteres, yin, 2').last,
        );
        await tester.pumpAndSettle();
      }
    }
    if (index < lines.length - 1) {
      await tester.tap(find.text('Linha seguinte'));
      await tester.pumpAndSettle();
    }
  }
}
