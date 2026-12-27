import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iching/app_name.dart';
import 'package:iching/main.dart';

void main() {
  testWidgets('opens and shows its name', (tester) async {
    await tester.pumpWidget(const IChingApp());
    expect(find.text(appName), findsOneWidget);
  });

  testWidgets('keeps the name on screen with text at 200%', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await tester.pumpWidget(const IChingApp());

    final name = tester.getRect(find.text(appName));
    expect(name.left, greaterThanOrEqualTo(0));
    expect(name.right, lessThanOrEqualTo(320));
    expect(tester.takeException(), isNull);
  });
}
