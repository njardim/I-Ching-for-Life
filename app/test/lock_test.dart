import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iching/app_name.dart';
import 'package:iching/device.dart';
import 'package:iching/widgets/coin_table.dart';
import 'package:iching/widgets/controls.dart';

import 'support.dart';

const _locked = {'welcomed': true, 'lock': true};
const _question = 'O que devo ver no meu trabalho?';

Future<void> _openSettings(WidgetTester tester) async {
  await press(tester, find.text('Índice'));
  await press(tester, find.text('Definições'));
}

final _unlock = find.text('Desbloquear');

/// Whether a finger would find a line of the page of the question.
bool _open(WidgetTester tester) =>
    _unlock.evaluate().isEmpty &&
    find.text('Começar').hitTestable().evaluate().isNotEmpty;

void main() {
  setUpAll(loadFonts);
  tearDown(
    () => TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    ),
  );

  testWidgets('without the lock nobody is asked anything', (tester) async {
    final phone = await openApp(tester);
    await changeLife(tester, const [AppLifecycleState.inactive]);
    expect(_open(tester), isTrue);
    await changeLife(tester, const [
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]);
    await returnToApp(tester);
    expect(_open(tester), isTrue);
    expect(phone.asked, isEmpty);
  });

  testWidgets('only the owner turns the lock on and off', (tester) async {
    final phone = await openApp(tester);
    await _openSettings(tester);
    final line = find.widgetWithText(SwitchLine, 'Bloquear a aplicação');
    bool on() => tester.widget<SwitchLine>(line).value;
    expect(on(), isFalse);

    phone.owner = () => Owner.notHere;
    await press(tester, line);
    expect(on(), isFalse);
    expect(phone.saved, isNot(contains('lock')));

    phone.owner = () => Owner.noCode;
    await press(tester, line);
    expect(on(), isFalse);
    expect(find.textContaining('não tem bloqueio de ecrã'), findsOneWidget);

    phone.owner = () => Owner.here;
    await press(tester, line);
    expect(on(), isTrue);
    expect(phone.saved['lock'], isTrue);
    expect(find.textContaining('não tem bloqueio de ecrã'), findsNothing);
    expect(_unlock, findsNothing);

    phone.owner = () => Owner.notHere;
    await press(tester, line);
    expect(phone.saved['lock'], isTrue);

    phone.owner = () => Owner.here;
    await press(tester, line);
    expect(phone.saved['lock'], isFalse);
    expect(phone.asked, List.filled(5, 'Confirme a sua identidade'));
  });

  testWidgets('it opens closed, and asks once by itself', (tester) async {
    final answer = Completer<Owner>();
    final phone = FakeDevice(_locked)..owner = () => answer.future;
    await openApp(tester, device: phone);
    expect(find.text(appName), findsOneWidget);
    expect(_open(tester), isFalse);
    expect(phone.asked, hasLength(1));

    // A touch while the phone is asking does not ask twice.
    await press(tester, _unlock);
    expect(phone.asked, hasLength(1));

    answer.complete(Owner.notHere);
    await tester.pumpAndSettle();
    expect(_open(tester), isFalse);
    expect(phone.asked, hasLength(1));

    phone.owner = () => Owner.here;
    await press(tester, _unlock);
    expect(_open(tester), isTrue);
    expect(find.text(appName), findsNothing);
  });

  testWidgets('it closes when it goes out of sight, and keeps the page', (
    tester,
  ) async {
    final phone = await openApp(tester, device: FakeDevice(_locked));
    expect(_open(tester), isTrue);
    await tester.enterText(find.byType(EditableText), _question);
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);

    // Nothing is seen on the way out, when nothing more will be drawn.
    await changeLife(tester, const [AppLifecycleState.inactive]);
    expect(find.text(appName), findsOneWidget);
    expect(find.text(_question).hitTestable(), findsNothing);
    expect(find.semantics.byLabel('Começar'), findsNothing);
    expect(_unlock, findsNothing);
    await changeLife(tester, const [
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]);

    phone.owner = () => Owner.notHere;
    await returnToApp(tester);
    expect(phone.asked, hasLength(2));
    expect(_open(tester), isFalse);
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.semantics.byLabel('Começar'), findsNothing);

    phone.owner = () => Owner.here;
    await press(tester, _unlock);
    expect(_open(tester), isTrue);
    expect(find.text(_question).hitTestable(), findsOneWidget);
  });

  testWidgets('a call or a notice covers the page but does not close it', (
    tester,
  ) async {
    final phone = await openApp(tester, device: FakeDevice(_locked));
    final uncovered = phone.uncovered;
    await changeLife(tester, const [AppLifecycleState.inactive]);
    expect(find.text(appName), findsOneWidget);
    await changeLife(tester, const [AppLifecycleState.resumed]);
    expect(_open(tester), isTrue);
    expect(phone.asked, hasLength(1));
    expect(phone.uncovered, uncovered + 1);
  });

  testWidgets('iOS shows the app only when the closed page is drawn', (
    tester,
  ) async {
    final phone = await openApp(tester, device: FakeDevice(_locked));
    await leaveApp(tester);
    phone
      ..owner = (() => Owner.notHere)
      ..uncovered = 0;
    for (final state in const [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    expect(phone.uncovered, 0);
    await tester.pump();
    expect(_unlock, findsOneWidget);
    expect(phone.uncovered, 0);
    await tester.pumpAndSettle();
    expect(phone.uncovered, 1);
  });

  testWidgets('a phone may ask on a page that takes the place of the app', (
    tester,
  ) async {
    late Completer<Owner> answer;
    final phone = FakeDevice(_locked)
      ..owner = () => (answer = Completer()).future;
    await openApp(tester, device: phone);
    await leaveApp(tester);
    // The answer comes before the app does.
    answer.complete(Owner.here);
    await tester.pump();
    await returnToApp(tester);
    expect(_open(tester), isTrue);
    expect(phone.asked, hasLength(1));

    // Leaving for real closes it. Saying no does not ask again and again.
    await leaveApp(tester);
    await returnToApp(tester);
    expect(phone.asked, hasLength(2));
    await leaveApp(tester);
    answer.complete(Owner.notHere);
    await tester.pump();
    await returnToApp(tester);
    expect(_open(tester), isFalse);
    expect(phone.asked, hasLength(2));
  });

  testWidgets('nothing behind the closed page moves', (tester) async {
    final phone = await openApp(tester, device: FakeDevice(_locked));
    await press(tester, find.text('Começar'));
    expect(find.byType(CoinTable), findsOneWidget);
    await leaveApp(tester);
    phone.owner = () => Owner.notHere;
    await returnToApp(tester);

    phone.played.clear();
    phone.shaker.add(null);
    await tester.pumpAndSettle();
    expect(phone.played, isEmpty);

    await goBack(tester);
    phone.owner = () => Owner.here;
    await press(tester, _unlock);
    expect(find.byType(CoinTable), findsOneWidget);
    phone.shaker.add(null);
    await tester.pumpAndSettle();
    expect(phone.played, isNotEmpty);
  });

  testWidgets('a phone that lost its code opens the app', (tester) async {
    final phone = FakeDevice(_locked)..owner = () => Owner.noCode;
    await openApp(tester, device: phone);
    expect(_open(tester), isTrue);
    expect(phone.saved['lock'], isTrue);
  });
}
