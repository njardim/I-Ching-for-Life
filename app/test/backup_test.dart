import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iching/backup.dart';
import 'package:iching/screens/backup.dart';
import 'package:iching/widgets/ink_field.dart';
import 'package:iching_core/iching_core.dart';
import 'package:iching_journal/iching_journal.dart';

import 'backup_example.dart';
import 'support.dart';

const _passphrase = 'rio lento vento norte';

/// Puts [count] readings in the journal of [phone], as an earlier use would.
void fill(FakeDevice phone, int count, {String notes = 'segredo'}) {
  final journal = Journal.open('${phone.folder.path}/journal.db');
  final now = Moment(DateTime(2026, 12, 20, 9));
  for (var i = 0; i < count; i++) {
    journal.save(
      Consultation(
        reading: Reading(List.filled(6, LineValue.youngYang)),
        coins: Coins.virtual,
        moment: now,
        number: i + 1,
      ),
      Remarks(question: 'Pergunta ${i + 1}', notes: notes),
      now: now,
      contentVersion: '1',
      language: 'pt-PT',
      texts: const {},
    );
  }
  journal.close();
}

List<ReadingRecord> readingsOf(FakeDevice phone) {
  final journal = Journal.open('${phone.folder.path}/journal.db');
  try {
    return journal.records();
  } finally {
    journal.close();
  }
}

void main() {
  setUpAll(loadFonts);

  Future<void> openBackup(WidgetTester tester) async {
    await press(tester, find.text('Índice'));
    await press(tester, find.text('Diário'));
    await press(tester, find.text('Cópia de segurança'));
  }

  Future<void> choose(
    WidgetTester tester,
    String passphrase, [
    String? again,
  ]) async {
    await tester.enterText(find.byType(InkField).first, passphrase);
    await tester.enterText(find.byType(InkField).last, again ?? passphrase);
    await press(tester, find.text('Criar a cópia'));
  }

  Future<void> restore(WidgetTester tester, String passphrase) async {
    await press(tester, find.text('Restaurar uma cópia'));
    await tester.enterText(find.byType(InkField), passphrase);
    await tester.pump();
    await press(tester, find.text('Restaurar'));
  }

  /// A backup of [count] readings made on another phone.
  Future<Uint8List> backupOf(WidgetTester tester, int count) async {
    final phone = FakeDevice();
    fill(phone, count);
    await openApp(tester, device: phone);
    await openBackup(tester);
    await press(tester, find.text('Fazer uma cópia'));
    await choose(tester, _passphrase);
    await tester.pumpWidget(const SizedBox());
    return phone.files.values.single;
  }

  testWidgets('a backup goes to another phone and only adds', (tester) async {
    final first = FakeDevice();
    fill(first, 3);
    await openApp(tester, device: first);
    await openBackup(tester);
    expect(find.text('Ainda não fez nenhuma cópia.'), findsOneWidget);
    await press(tester, find.text('Fazer uma cópia'));
    // Said before there is a file.
    expect(find.textContaining('ninguém consegue abrir'), findsOneWidget);
    await choose(tester, _passphrase);
    expect(find.text('Cópia guardada.'), findsOneWidget);
    expect(find.text('Última cópia: 27 de dezembro de 2026'), findsOneWidget);
    expect(first.saved['lastBackup'], '2026-12-27');
    expect(first.files.keys, ['i-ching-2026-12-27.iching']);
    await goBack(tester);
    expect(find.text('Última cópia: 27 de dezembro de 2026'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    final second = FakeDevice();
    fill(second, 1, notes: 'só daqui');
    await openApp(tester, device: second);
    await openBackup(tester);
    second.picks = () => first.files.values.single;
    // The keyboard may add a space.
    await restore(tester, '$_passphrase ');
    expect(find.text('Leituras acrescentadas: 3.'), findsOneWidget);
    expect(
      readingsOf(second).map((record) => record.remarks.notes),
      unorderedEquals(['só daqui', 'segredo', 'segredo', 'segredo']),
    );

    // The same file again.
    await restore(tester, _passphrase);
    expect(
      find.text(
        'Leituras acrescentadas: 0.\nLeituras que já estavam no diário: 3.',
      ),
      findsOneWidget,
    );
    expect(readingsOf(second), hasLength(4));
  });

  testWidgets('a passphrase is long enough and written twice', (tester) async {
    final phone = FakeDevice();
    fill(phone, 1);
    await openApp(tester, device: phone);
    await openBackup(tester);
    await press(tester, find.text('Fazer uma cópia'));
    // The space at the end does not count.
    await choose(tester, 'sete le ');
    expect(find.text('Escreva pelo menos 8 caracteres.'), findsOneWidget);
    await choose(tester, _passphrase, 'rio lento vento sul');
    expect(find.text('As duas frases-passe não são iguais.'), findsOneWidget);
    expect(phone.files, isEmpty);

    // Dots, until the user asks to see it.
    bool dots() => tester
        .widgetList<EditableText>(find.byType(EditableText))
        .every((field) => field.obscureText);
    for (final field in tester.widgetList<EditableText>(
      find.byType(EditableText),
    )) {
      expect(field.autocorrect, isFalse);
      expect(field.enableSuggestions, isFalse);
      expect(field.enableIMEPersonalizedLearning, isFalse);
    }
    expect(dots(), isTrue);
    await press(tester, find.text('Mostrar o que escrevo'));
    expect(dots(), isFalse);

    await choose(tester, 'oito let');
    expect(phone.files, hasLength(1));
  });

  testWidgets('giving up or failing leaves no date and says so', (
    tester,
  ) async {
    final phone = FakeDevice();
    fill(phone, 1);
    await openApp(tester, device: phone);
    await openBackup(tester);
    await press(tester, find.text('Fazer uma cópia'));
    phone.keeps = () => false;
    await choose(tester, _passphrase);
    expect(find.text('Escolha uma frase-passe'), findsOneWidget);
    expect(find.textContaining('Não foi possível'), findsNothing);

    phone.keeps = () => throw PlatformException(code: 'files');
    await choose(tester, _passphrase);
    expect(
      find.textContaining('Não foi possível guardar a cópia.'),
      findsOneWidget,
    );
    expect(phone.saved, isNot(contains('lastBackup')));
  });

  testWidgets('nothing else happens while the phone encrypts', (tester) async {
    final phone = FakeDevice();
    fill(phone, 1);
    await openApp(tester, device: phone);
    await openBackup(tester);
    await press(tester, find.text('Fazer uma cópia'));
    final done = Completer<void>();
    phone.cipher = done.future;
    await choose(tester, _passphrase);
    expect(find.text('A cifrar a cópia…'), findsOneWidget);
    await goBack(tester);
    await press(tester, find.text('Criar a cópia'));
    expect(find.text('Escolha uma frase-passe'), findsOneWidget);
    done.complete();
    await tester.pumpAndSettle();
    expect(find.text('Cópia guardada.'), findsOneWidget);
    expect(phone.files, hasLength(1));
  });

  testWidgets('a file that does not open changes nothing', (tester) async {
    final file = await backupOf(tester, 2);
    final phone = FakeDevice();
    fill(phone, 1);
    await openApp(tester, device: phone);
    await openBackup(tester);

    const wrong =
        'A frase-passe não abre esta cópia, ou o ficheiro está danificado. '
        'O diário está como estava.';
    phone.picks = () => file;
    await restore(tester, 'outra frase qualquer');
    expect(find.text(wrong), findsOneWidget);
    // It can be tried again on the same page.
    await tester.enterText(find.byType(InkField), 'ainda outra frase');
    await press(tester, find.text('Restaurar'));
    expect(find.text(wrong), findsOneWidget);
    await goBack(tester);

    final damaged = Uint8List.fromList(file)..[60] ^= 1;
    phone.picks = () => damaged;
    await restore(tester, _passphrase);
    expect(find.text(wrong), findsOneWidget);
    await goBack(tester);

    // Before asking for the passphrase.
    const notOurs =
        'Este ficheiro não é uma cópia do diário, ou está '
        'danificado. O diário está como estava.';
    for (final (picks, words) in <(Uint8List? Function(), String)>[
      (() => utf8.encode('Uma carta'), notOurs),
      (() => throw PlatformException(code: 'large'), notOurs),
      (
        () => Uint8List.fromList(file)..[7] = 2,
        'Esta cópia foi feita por uma versão mais recente da aplicação. '
            'Atualize a aplicação para a abrir.',
      ),
      (
        () => throw PlatformException(code: 'files'),
        'Não foi possível restaurar. O diário está como estava. Veja se o '
            'telemóvel ainda tem espaço e tente outra vez.',
      ),
    ]) {
      phone.picks = picks;
      await press(tester, find.text('Restaurar uma cópia'));
      expect(find.text(words), findsOneWidget);
    }
    phone.picks = () => null;
    await press(tester, find.text('Restaurar uma cópia'));
    expect(find.textContaining('O diário está como estava'), findsNothing);
    expect(readingsOf(phone), hasLength(1));
  });

  testWidgets('two taps open the page of the system once', (tester) async {
    final phone = FakeDevice();
    fill(phone, 1);
    await openApp(tester, device: phone);
    await openBackup(tester);
    var opened = 0;
    var answer = Completer<Uint8List?>();
    phone.picks = () {
      opened++;
      return answer.future;
    };
    final restore = find.text('Restaurar uma cópia');
    await tester.ensureVisible(restore);
    await tester.tap(restore);
    await tester.tap(restore);
    expect(opened, 1);
    answer.complete(null);
    await tester.pumpAndSettle();
    answer = Completer()..complete(null);
    await press(tester, restore);
    expect(opened, 2);
  });

  testWidgets('there is nothing to back up in an empty journal', (
    tester,
  ) async {
    await openApp(tester);
    await openBackup(tester);
    expect(find.text('Fazer uma cópia'), findsNothing);
    expect(
      find.text('O diário ainda não tem leituras para copiar.'),
      findsOneWidget,
    );
    expect(find.text('Restaurar uma cópia'), findsOneWidget);
  });

  group('what losing the phone means is said', () {
    Future<void> saveOne(WidgetTester tester) async {
      await press(tester, find.text('Começar'));
      await throwAll(tester);
      await press(tester, find.text('Ler'));
      await press(tester, find.text('Guardar'));
      await press(tester, find.text('Guardar'));
      expect(find.text('Guardada no diário.'), findsOneWidget);
    }

    final notice = find.textContaining('Se o perder sem uma cópia');

    testWidgets('once, after the fifth reading', (tester) async {
      final phone = FakeDevice();
      fill(phone, 3);
      await openApp(tester, device: phone);
      await saveOne(tester);
      expect(notice, findsNothing);
      await goBack(tester);
      await saveOne(tester);
      expect(notice, findsOneWidget);
      await press(tester, find.text('Cópia de segurança'));
      expect(find.byType(BackupScreen), findsOneWidget);
      await goBack(tester);
      await goBack(tester);
      await saveOne(tester);
      expect(notice, findsNothing);
    });

    testWidgets('never to who has a backup', (tester) async {
      final phone = FakeDevice({'welcomed': true, 'lastBackup': '2026-12-01'});
      fill(phone, 4);
      await openApp(tester, device: phone);
      await saveOne(tester);
      expect(notice, findsNothing);
    });
  });

  group('deleting everything', () {
    Future<void> erase(WidgetTester tester, String answer) async {
      await press(tester, find.text('Índice'));
      await press(tester, find.text('Diário'));
      await press(tester, find.text('Apagar tudo'));
      expect(find.text('Apagar todo o diário?'), findsOneWidget);
      await press(tester, find.text(answer).last);
    }

    testWidgets('empties the journal and leaves the settings', (tester) async {
      final settings = {
        'welcomed': true,
        'paper': 'night',
        'lock': true,
        'lastBackup': '2026-12-01',
      };
      final phone = FakeDevice({...settings});
      fill(phone, 5);
      await openApp(tester, device: phone);
      await erase(tester, 'Manter');
      expect(readingsOf(phone), hasLength(5));

      await press(tester, find.text('Apagar tudo'));
      await press(tester, find.text('Apagar tudo').last);
      expect(phone.saved, settings);
      // A new journal, with nothing of the old one in its files.
      expect(readingsOf(phone), isEmpty);
      for (final file in phone.folder.listSync().whereType<File>()) {
        expect(latin1.decode(file.readAsBytesSync()), isNot(contains('segr')));
      }
      expect(phone.forgotten, 1);
      expect(
        find.textContaining('Ainda não guardou nenhuma leitura'),
        findsOneWidget,
      );
      // Nothing is left to delete, but a backup can still come back.
      expect(find.text('Apagar tudo'), findsNothing);
      expect(find.text('Última cópia: 1 de dezembro de 2026'), findsOneWidget);
    });

    testWidgets('is not offered below what a search found', (tester) async {
      final phone = FakeDevice();
      fill(phone, 5);
      await openApp(tester, device: phone);
      await press(tester, find.text('Índice'));
      await press(tester, find.text('Diário'));
      await tester.enterText(find.byType(InkField), 'Pergunta 3');
      await tester.pumpAndSettle();
      expect(find.text('Pergunta 3'), findsWidgets);
      expect(find.text('Apagar tudo'), findsNothing);
      expect(find.text('Cópia de segurança'), findsNothing);
    });

    testWidgets('works on a journal that does not open', (tester) async {
      final phone = FakeDevice();
      File('${phone.folder.path}/journal.db')
          .writeAsStringSync('not a journal ' * 100);
      await openApp(tester, device: phone);
      await erase(tester, 'Apagar tudo');
      expect(readingsOf(phone), isEmpty);
      expect(phone.saved, {'welcomed': true});
    });
  });

  test('the example is the file that both systems must open', () {
    final file = base64Decode(backupExample);
    expect(File('../tools/backup/example.iching').readAsBytesSync(), file);
    expect(
      File('../tools/backup/example.json').readAsStringSync(),
      backupExampleContent,
    );
    final header = BackupHeader.read(file);
    expect(header.iterations, 20000);
    final journal = Journal.inMemory();
    addTearDown(journal.close);
    final content = BackupContent.decode(utf8.encode(backupExampleContent));
    expect(journal.restore(content), (added: 1, known: 0));
    expect(journal.backUp().encode(), utf8.encode(backupExampleContent));
    expect(
      backupExamplePassphrase.length,
      greaterThan(Backups.shortestPassphrase),
    );
  });
}
