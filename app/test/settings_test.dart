import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iching/preview.dart';
import 'package:iching/settings.dart';
import 'package:iching/theme.dart';

import 'support.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('the first start shows three pages, once', (tester) async {
    final phone = await openApp(tester, device: FakeDevice(const {}));
    await press(tester, find.text('Seguinte'));
    await press(tester, find.text('Seguinte'));
    await press(tester, find.text('Começar'));
    expect(find.text('Qual é a sua pergunta?'), findsOneWidget);
    expect(phone.saved, {'welcomed': true});

    await tester.pumpWidget(const SizedBox());
    await openApp(tester, device: phone);
    expect(find.text('Qual é a sua pergunta?'), findsOneWidget);
  });

  testWidgets('large letters are two points larger, all of them', (
    tester,
  ) async {
    double size(String text) {
      final found = find.text(text);
      final Text(:style, :textSpan) = tester.widget(found);
      final written = (style ?? textSpan?.style)!.fontSize!;
      return MediaQuery.textScalerOf(tester.element(found)).scale(written) -
          written;
    }

    await openApp(tester);
    await press(tester, find.text('Índice'));
    await press(tester, find.text('Definições'));
    const texts = ['Definições', 'Som', 'Normal'];
    expect(texts.map(size), everyElement(0));
    final before = tester.getSize(find.text('Som')).height;
    await press(tester, find.text('Grande'));
    expect(texts.map(size), everyElement(2));
    expect(tester.getSize(find.text('Som')).height, greaterThan(before));
    await press(tester, find.text('Normal'));
    expect(texts.map(size), everyElement(0));
  });

  test('large letters come on top of the size in the phone, up to twice', () {
    const large = TextSize.large, normal = TextSize.normal;
    expect(normal.on(const TextScaler.linear(1.5)).scale(20), 30);
    expect(large.on(TextScaler.noScaling).scale(20), 22);
    expect(large.on(const TextScaler.linear(1.5)).scale(20), 33);
    expect(large.on(const TextScaler.linear(1.9)).scale(20), 40);
    expect(large.on(const TextScaler.linear(2.5)).scale(20), 50);
  });

  testWidgets('every setting is saved', (tester) async {
    final phone = await openApp(tester);
    await press(tester, find.text('Índice'));
    await press(tester, find.text('Definições'));
    await press(tester, find.text('Noite'));
    expect(Ink.of(tester.element(find.text('Noite'))), Ink.night);
    for (final name in const [
      'Som',
      'Vibração',
      'Agitar para lançar',
      'Lançamento mais rápido',
      'Notas sobre as fontes',
    ]) {
      await press(tester, find.text(name));
    }
    await press(tester, find.text('Grande'));
    await press(tester, find.text('English'));
    expect(find.text('Settings'), findsOneWidget);
    expect(phone.saved, {
      'welcomed': true,
      'paper': 'night',
      'textSize': 'large',
      'sound': false,
      'touch': false,
      'shake': false,
      'faster': true,
      'sourceNotes': false,
      'language': 'en-GB',
    });
    await press(tester, find.text('Same as system').first);
    expect(find.text('Definições'), findsOneWidget);
    expect(phone.saved['language'], isNull);
  });

  testWidgets('without vibration no switch vibrates', (tester) async {
    var touches = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method.startsWith('Haptic')) touches++;
        return null;
      },
    );
    await openApp(tester);
    await press(tester, find.text('Índice'));
    await press(tester, find.text('Definições'));
    await press(tester, find.text('Som'));
    expect(touches, 1);
    await press(tester, find.text('Vibração'));
    await press(tester, find.text('Som'));
    expect(touches, 1);
    await press(tester, find.text('Vibração'));
    expect(touches, 2, reason: 'it shows what was turned on');
  });

  test('a test version says how fast it was, once it knows', () {
    final measures = Measures();
    expect(measures.words, isEmpty);
    final before = DateTime.now().microsecondsSinceEpoch - 1;
    measures
      ..castBegins()
      // Told late: it was drawn before the cast.
      ..drawn(at: before, took: 90000);
    final now = DateTime.now().microsecondsSinceEpoch;
    measures
      ..drawn(at: now, took: 9000)
      ..drawn(at: now, took: 20600)
      ..castEnds()
      ..drawn(at: now + 60000000, took: 90000);
    expect(measures.words, [
      'O último lançamento teve 2 imagens. Passaram de 17 ms: 1. '
          'A mais lenta: 21 ms.',
    ]);
  });

  testWidgets('damaged settings fall back to the first values', (tester) async {
    await openApp(
      tester,
      device: FakeDevice({
        'welcomed': true,
        'paper': 'purple',
        'sound': 'yes',
        'language': 'tlh',
      }),
    );
    expect(find.text('Qual é a sua pergunta?'), findsOneWidget);
  });

  testWidgets('notes on the sources can be turned off', (tester) async {
    Future<void> openLine(FakeDevice phone) async {
      await openApp(tester, device: phone, size: const Size(390, 6000));
      await press(tester, find.text('Índice'));
      await press(tester, find.text('Os 64 hexagramas'));
      await press(tester, find.textContaining(RegExp('^26, ')));
      await press(tester, find.text('Linha 3'));
    }

    final note = find.textContaining(
      'Nota sobre as fontes. ',
      findRichText: true,
    );
    await openLine(FakeDevice());
    expect(find.textContaining('Bons cavalos a galope.'), findsWidgets);
    expect(note, findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await openLine(FakeDevice({'welcomed': true, 'sourceNotes': false}));
    expect(note, findsNothing);
  });

  group('language', () {
    Future<void> expectTitle(
      WidgetTester tester,
      List<Locale> phone,
      String title,
      Locale locale,
    ) async {
      await openApp(tester, languages: phone);
      final found = find.text(title);
      expect(found, findsOneWidget);
      expect(Localizations.localeOf(tester.element(found)), locale);
    }

    const pt = 'Qual é a sua pergunta?';
    const en = 'What is your question?';
    const ptPT = Locale('pt', 'PT');
    const enGB = Locale('en', 'GB');

    testWidgets('a Brazilian phone gets European Portuguese', (tester) async {
      await expectTitle(tester, const [Locale('pt', 'BR')], pt, ptPT);
    });
    testWidgets('an American phone gets British English', (tester) async {
      await expectTitle(tester, const [Locale('en', 'US')], en, enGB);
    });
    testWidgets('a phone in a language we lack gets English', (tester) async {
      await expectTitle(tester, const [Locale('ja', 'JP')], en, enGB);
    });
    testWidgets('the order of the phone counts', (tester) async {
      await expectTitle(
        tester,
        const [Locale('ja', 'JP'), Locale('pt', 'BR'), Locale('en', 'US')],
        pt,
        ptPT,
      );
    });
    testWidgets('it follows the phone while the app is open', (tester) async {
      await openApp(tester);
      await tester.enterText(find.byType(EditableText), 'Uma pergunta');
      tester.platformDispatcher.localesTestValue = const [enGB];
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pumpAndSettle();
      expect(find.text(en), findsOneWidget);
      expect(find.text('Uma pergunta'), findsOneWidget);
    });
  });
}
