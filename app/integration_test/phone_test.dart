import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iching/app.dart';
import 'package:iching/device.dart';
import 'package:iching/widgets/coin_table.dart';
import 'package:iching_content/iching_content.dart';
import 'package:integration_test/integration_test.dart';

/// Runs on a phone, with its own database, chance and native code: what the
/// other tests replace or run on Linux. See `.github/workflows/device.yml`.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a saved reading is there when the app opens again', (
    tester,
  ) async {
    // Types without the keyboard of the phone, which moves the page while the
    // test looks for the next place to touch.
    tester.testTextInput.register();
    addTearDown(tester.testTextInput.unregister);
    final phone = PhoneDevice();
    await phone.saveSetting('welcomed', true);
    const question = 'What should I see in my work?';

    Future<Phrases> open() async {
      await tester.pumpWidget(const SizedBox());
      final start = await Start.load(phone, preview: true);
      await tester.pumpWidget(IChingApp(start));
      await tester.pumpAndSettle();
      return start.library.phrases;
    }

    Future<void> press(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    var phrases = await open();
    await tester.enterText(find.byType(EditableText), question);
    await press(find.text(phrases(Phrase.begin)));
    for (var i = 0; i < 6; i++) {
      await press(find.byType(CoinTable));
    }
    await press(find.text(phrases(Phrase.read)));
    await press(find.text(phrases(Phrase.save)));
    expect(
      find.textContaining(phrases(Phrase.numberOfDay, {'n': 1})),
      findsOneWidget,
    );
    await press(find.text(phrases(Phrase.tagCareer)));
    await press(find.text(phrases(Phrase.save)));
    expect(find.text(phrases(Phrase.saved)), findsOneWidget);

    phrases = await open();
    await press(find.text(phrases(Phrase.contents)));
    await press(find.text(phrases(Phrase.journal)));
    await press(find.text(question));
    expect(find.text(phrases(Phrase.tagCareer)), findsOneWidget);

    final folder = await phone.journalFolder();
    expect(File('$folder/journal.db').existsSync(), isTrue);
    if (Platform.isAndroid) expect(folder, contains('/no_backup/'));
  });
}
