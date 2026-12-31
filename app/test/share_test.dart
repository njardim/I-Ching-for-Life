import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iching/screens/share.dart';
import 'package:iching/widgets/reading_card.dart';
import 'package:iching_core/iching_core.dart';

import 'support.dart';

const _sixtyLine3 = [
  LineValue.youngYang,
  LineValue.youngYang,
  LineValue.oldYin,
  LineValue.youngYin,
  LineValue.youngYang,
  LineValue.youngYin,
];

const _question = 'O que devo ver no meu trabalho?';

/// A phone whose share page does not open.
class _NoShare extends FakeDevice {
  _NoShare(this.failure);

  final Exception failure;
  int tries = 0;

  @override
  Future<void> shareText(String text) {
    tries++;
    throw failure;
  }
}

void main() {
  setUpAll(loadFonts);

  Future<FakeDevice> openReading(
    WidgetTester tester, {
    FakeDevice? device,
    List<LineValue> coins = _sixtyLine3,
    String question = _question,
  }) async {
    final phone = await openApp(tester, device: device, coins: coins);
    await tester.enterText(find.byType(EditableText), question);
    await press(tester, find.text('Começar'));
    await throwAll(tester);
    await press(tester, find.text('Ler'));
    return phone;
  }

  /// Touches the share action at the foot of the share page.
  Future<void> send(WidgetTester tester) async {
    final action = find.text('Partilhar').last;
    await tester.ensureVisible(action);
    await tester.pumpAndSettle();
    await tester.tap(action);
    // The picture is made outside the clock of the test.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('as text, the question goes only when the user says so', (
    tester,
  ) async {
    final phone = await openReading(tester);
    await press(tester, find.text('Partilhar'));
    await press(tester, find.text('Texto'));
    expect(find.text(_question), findsNothing);
    await send(tester);
    final text = phone.shared.single as String;
    expect(text, startsWith('60, Medida (節, Jié)\n\nPrevalece a linha 3\n'));
    expect(text, contains('Sem medida, depois suspiros'));
    expect(text, contains('Linhas mutáveis: 3'));
    expect(text, contains('Hexagrama transformado: 5, '));
    expect(text, endsWith('\n\nI Ching for Life'));
    expect(text, isNot(contains(_question)));
    // What is on the page is what goes.
    expect(find.text(text), findsOneWidget);

    await press(tester, find.text('Incluir a minha pergunta'));
    await send(tester);
    expect(phone.shared.last, '$_question\n\n$text');
  });

  testWidgets('as a picture, the same', (tester) async {
    final phone = await openReading(tester);
    await press(tester, find.text('Partilhar'));
    final onCard = find.descendant(
      of: find.byType(ReadingCard),
      matching: find.text(_question),
    );
    expect(onCard, findsNothing);
    await send(tester);
    final png = ByteData.sublistView(phone.shared.single as Uint8List);
    expect(png.getUint32(0), 0x89504E47, reason: 'a PNG file');
    expect(png.getUint32(16), 1080, reason: 'its width');
    await press(tester, find.text('Incluir a minha pergunta'));
    expect(onCard, findsOneWidget);
    await send(tester);
    final taller = ByteData.sublistView(phone.shared.last as Uint8List);
    expect(taller.getUint32(20), greaterThan(png.getUint32(20)));
  });

  testWidgets('without a question there is nothing to include', (tester) async {
    await openReading(tester, question: '');
    await press(tester, find.text('Partilhar'));
    expect(find.text('Incluir a minha pergunta'), findsNothing);
  });

  testWidgets('topics and notes never go', (tester) async {
    final phone = await openReading(tester);
    await press(tester, find.text('Guardar'));
    await press(tester, find.text('Carreira'));
    await tester.enterText(find.byType(EditableText).last, 'Só para mim');
    await press(tester, find.text('Guardar'));
    await press(tester, find.text('Partilhar'));
    await press(tester, find.text('Incluir a minha pergunta'));
    final card = find.byType(ReadingCard);
    for (final secret in const ['Só para mim', 'Carreira']) {
      expect(
        find.descendant(of: card, matching: find.textContaining(secret)),
        findsNothing,
      );
    }
    await press(tester, find.text('Texto'));
    await send(tester);
    expect(phone.shared.single, contains(_question));
    expect(phone.shared.single, isNot(contains('Só para mim')));
    expect(phone.shared.single, isNot(contains('Carreira')));
    expect(phone.shared.single, isNot(contains('2026')));
  });

  testWidgets('a picture is the same with any size of text', (tester) async {
    final phone = await openReading(tester);
    await press(tester, find.text('Partilhar'));
    await send(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await tester.pumpAndSettle();
    await send(tester);
    expect(phone.shared.last, phone.shared.first);
  });

  for (final failure in [
    PlatformException(code: 'share'),
    // Such as a picture that the phone cannot make.
    Exception('Another one'),
  ]) {
    testWidgets('a phone that cannot share says so: $failure', (tester) async {
      final phone = _NoShare(failure);
      await openReading(tester, device: phone);
      await press(tester, find.text('Partilhar'));
      await press(tester, find.text('Texto'));
      for (var tries = 1; tries <= 2; tries++) {
        await send(tester);
        expect(
          find.textContaining('Não foi possível abrir a partilha'),
          findsOneWidget,
        );
        expect(phone.tries, tries, reason: 'it can be tried again');
      }
      expect(find.byType(ShareScreen), findsOneWidget);
    });
  }

  group('every kind of answer', () {
    for (final (name, numbers, parts) in const [
      (
        'no line changes',
        [7, 7, 8, 8, 7, 8],
        ['Prevalece o juízo', 'Nenhuma linha muda'],
      ),
      (
        'all six change, in the first hexagram',
        [9, 9, 9, 9, 9, 9],
        ['E o texto das seis linhas', '1, Vigor (乾'],
      ),
    ]) {
      testWidgets(name, (tester) async {
        final phone = await openReading(
          tester,
          coins: Reading.fromNumbers(numbers).lines,
        );
        await press(tester, find.text('Partilhar'));
        expect(tester.takeException(), isNull);
        await press(tester, find.text('Texto'));
        await send(tester);
        for (final part in parts) {
          expect(phone.shared.single, contains(part));
        }
      });
    }
  });
}
