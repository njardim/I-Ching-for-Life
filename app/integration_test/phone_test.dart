import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iching/app.dart';
import 'package:iching/device.dart';
import 'package:iching/widgets/coin_table.dart';
import 'package:iching_content/iching_content.dart';
import 'package:iching_journal/iching_journal.dart';
import 'package:integration_test/integration_test.dart';

import '../test/backup_example.dart';

/// A picture of one black point.
const _dot =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAAAAAA6fptVAAAACklEQVR42mNgAAAAAgAB5Sfe'
    '/AAAAABJRU5ErkJggg==';

/// Runs on a phone, with its own database, chance and native code: what the
/// other tests replace or run on Linux. See `.github/workflows/device.yml`.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // The key is slow to make on purpose: one took 17 seconds on the Android 11 of
  // CI, and the test makes two. Tests have 30 seconds unless they ask for more.
  const slowKeys = Timeout(Duration(minutes: 3));

  test('the phone opens and makes the example backup', () async {
    final phone = PhoneDevice();
    final file = base64Decode(backupExample);
    final content = utf8.encode(backupExampleContent);
    final header = BackupHeader.read(file);
    final sealed = header.sealedIn(file);
    const passphrase = backupExamplePassphrase;
    expect(await phone.unseal(header, passphrase, sealed), content);
    expect(await phone.seal(header, passphrase, content), sealed);
    // The same letters, with the accent apart.
    final apart = passphrase.replaceAll('ã', 'a\u0303');
    expect(await phone.unseal(header, apart, sealed), content);
    expect(await phone.unseal(header, 'a montanha', sealed), isNull);
    final damaged = Uint8List.fromList(sealed)..[3] ^= 1;
    expect(await phone.unseal(header, passphrase, damaged), isNull);

    // As the app does it, with a header of its own.
    final random = await phone.randomBytes(BackupHeader.randomLength);
    expect(random, isNot(await phone.randomBytes(random.length)));
    final fresh = BackupHeader.fresh(random);
    final watch = Stopwatch()..start();
    final own = await phone.seal(fresh, passphrase, content);
    // Seen in the output of the test: how long a user waits.
    debugPrint('A backup took ${watch.elapsedMilliseconds} ms to encrypt.');
    expect(await phone.unseal(fresh, passphrase, own), content);
  }, timeout: slowKeys);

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

    // Last, because the page of the system stays in front.
    await phone.shareText(question);
    await phone.shareImage(base64Decode(_dot));
  });
}
