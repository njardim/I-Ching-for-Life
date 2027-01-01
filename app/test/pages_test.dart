import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iching/device.dart';
import 'package:iching/widgets/coin_table.dart';
import 'package:iching/widgets/controls.dart';
import 'package:iching/widgets/passage.dart';
import 'package:iching_core/iching_core.dart';

import 'support.dart';

/// Where Android explains the size of what is touched, as Flutter gives it.
const _tapTargetLink =
    'https://support.google.com/accessibility/android/answer/7101858?hl=en';

/// Flutter's rule for the size of what is touched, which also leaves out what
/// the edge of a scrolled page cuts: Flutter means to, but compares the two in
/// different coordinates, and so fails a button half scrolled out of sight.
class _TapTargets extends MinimumTapTargetGuideline {
  _TapTargets(this.edges)
    : super(size: const Size(48, 48), link: _tapTargetLink);

  /// The top and bottom of every scrolling part of the page, on the screen.
  final List<double> edges;

  @override
  bool shouldSkipNode(SemanticsNode node) {
    if (super.shouldSkipNode(node)) return true;
    var rect = node.rect;
    for (SemanticsNode? up = node; up != null; up = up.parent) {
      if (up.transform case final transform?) {
        rect = MatrixUtils.transformRect(transform, rect);
      }
    }
    return edges.any(
      (edge) =>
          (rect.top - edge).abs() < .01 || (rect.bottom - edge).abs() < .01,
    );
  }
}

/// A letter of our alphabet.
final _letter = RegExp(r'\p{Script=Latin}', unicode: true);

/// Hexagram 1 with six old lines: the longest answer there is.
final _longest = List.filled(6, LineValue.oldYang);

/// The words that lead through the app, by language.
const _words = {
  'pt': [
    'Saltar',
    'Como perguntar',
    'Índice',
    'Os 64 hexagramas',
    'Aprender',
    'Comparar as traduções',
    'Definições',
    'Acerca e privacidade',
    'Licenças',
    'Começar',
    'Ler',
    'As minhas moedas',
    'É uma leitura antiga',
    'Continuar a ler',
    'Partilhar',
    'Texto',
    'Guardar',
    'Relacionamentos',
    'Continuar a escrever',
    'Editar pergunta, temas e notas',
    'Apagar',
    'Manter',
    'Diário',
    'Filtros',
    'Desde',
    'Qualquer hexagrama',
    'Bloquear a aplicação',
    'Desbloquear',
    'Cópia de segurança',
    'Fazer uma cópia',
    'Criar a cópia',
    'Restaurar uma cópia',
    'Restaurar',
    'Apagar tudo',
  ],
  'en': [
    'Skip',
    'How to ask',
    'Contents',
    'The 64 hexagrams',
    'Learn',
    'Compare the translations',
    'Settings',
    'About and privacy',
    'Licences',
    'Begin',
    'Read',
    'My own coins',
    'This is an old reading',
    'Keep reading',
    'Share',
    'Text',
    'Save',
    'Relationships',
    'Keep writing',
    'Edit question, topics and notes',
    'Delete',
    'Keep',
    'Journal',
    'Filters',
    'From',
    'Any hexagram',
    'Lock the app',
    'Unlock',
    'Backup',
    'Make a backup',
    'Create the backup',
    'Restore a backup',
    'Restore',
    'Delete everything',
  ],
};

const _notes =
    'Falei com a Ana antes de lançar as moedas.\n'
    'Voltar a ler em março, quando o projeto acabar.';

const _passphrase = 'rio lento vento norte';

void main() {
  setUpAll(loadFonts);

  /// Opens every page and calls [look] on each.
  Future<void> visit(
    WidgetTester tester,
    FakeDevice device,
    List<String> words,
    Future<void> Function(String page) look,
  ) async {
    final [
      skip,
      asking,
      contents,
      hexagrams,
      learn,
      translations,
      settings,
      about,
      licences,
      begin,
      read,
      myCoins,
      old,
      stay,
      share,
      asText,
      save,
      topic,
      writeOn,
      edit,
      delete,
      keep,
      journal,
      filters,
      from,
      anyHexagram,
      lock,
      unlock,
      backup,
      makeBackup,
      create,
      restoreBackup,
      restore,
      erase,
    ] = words;
    Future<void> touch(Finder finder) => press(tester, finder);
    Future<void> back() => goBack(tester);

    await look('welcome');
    await touch(find.text(skip));
    await look('ask');
    await touch(find.text(asking));
    await look('asking');
    await back();
    await touch(find.text(contents));
    await look('contents');
    await touch(find.text(hexagrams));
    // Its rows are made only when they come into sight.
    final list = find.byType(CustomScrollView);
    final rows = find.descendant(of: list, matching: find.byType(Scrollable));
    final all = tester.state<ScrollableState>(rows);
    while (true) {
      await look('hexagrams, from ${all.position.pixels}');
      if (all.position.extentAfter == 0) break;
      await tester.drag(list, const Offset(0, -400));
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('64, '), findsOneWidget);
    final sixty = find.textContaining('60, ');
    await tester.scrollUntilVisible(sixty, -100, scrollable: rows);
    await touch(sixty);
    await look('hexagram');
    await back();
    await back();
    for (final page in [learn, settings, about]) {
      await touch(find.text(page));
      await look(page);
      if (page == learn) {
        // Its sections open one by one, and the page grows.
        final sections = find.byType(FoldingSection);
        expect(sections, findsWidgets);
        for (var i = 0; i < sections.evaluate().length; i++) {
          final title = find.descendant(
            of: sections.at(i),
            matching: find.byType(Press),
          );
          await touch(title);
          // Back to the top, or a title above is half out of sight.
          await tester.drag(
            find.byType(SingleChildScrollView),
            const Offset(0, 9999),
          );
          await tester.pumpAndSettle();
          await look('$page, section ${i + 1}');
          await touch(title);
        }
      }
      if (page == learn) {
        await touch(find.text(translations));
        await look('the translations');
        await back();
      }
      if (page == about) {
        await touch(find.text(licences));
        await look('licences');
        await back();
      }
      await back();
    }
    await back();

    await touch(find.text(begin));
    await look('cast');
    for (var i = 0; i < 6; i++) {
      await touch(find.byType(CoinTable));
    }
    await look('cast, six lines');
    await touch(find.text(read));
    await look('reading');
    await back();
    await look('leave?');
    await touch(find.text(stay));
    await touch(find.text(share));
    await look('share a picture');
    await touch(find.text(asText));
    // Back to the top, or the choices are half out of sight.
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 400));
    await tester.pumpAndSettle();
    await look('share a text');
    await back();
    // From here to the journal, and all that can be done there.
    await touch(find.text(save));
    await look('save');
    await touch(find.text(topic));
    await tester.enterText(find.byType(EditableText).last, _notes);
    await tester.pumpAndSettle();
    await look('save, with notes');
    await back();
    await look('leave without saving?');
    await touch(find.text(writeOn));
    await touch(find.text(save));
    await look('record');
    await touch(find.text(edit));
    await look('edit');
    await back();
    await touch(find.text(delete));
    await look('delete?');
    await touch(find.text(keep));
    await back();
    await touch(find.text(contents));
    await touch(find.text(journal));
    await look('journal');
    await touch(find.text(filters));
    await touch(find.text(topic));
    await touch(find.text(from));
    await look('filters');
    await touch(find.text(anyHexagram).first);
    await look('choose');
    await back();
    await back();
    await back();

    await touch(find.text(myCoins));
    await touch(find.text(begin));
    await touch(find.text(old));
    await look('real coins');
    await back();

    await touch(find.text(contents));
    await touch(find.text(settings));
    device.owner = () => Owner.noCode;
    await touch(find.text(lock));
    await look('lock without a code');
    device.owner = () => Owner.here;
    await touch(find.text(lock));
    device.owner = () => Owner.notHere;
    await leaveApp(tester);
    await returnToApp(tester);
    await look('locked');
    device.owner = () => Owner.here;
    await touch(find.text(unlock));
    await back();

    await touch(find.text(journal));
    // The end of a list is made only when it comes into sight.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -9999));
    await tester.pumpAndSettle();
    await look('journal, the end');
    await touch(find.text(backup));
    await look('backup');
    await touch(find.text(makeBackup));
    await touch(find.text(create));
    await look('a new passphrase');
    for (final field in [0, 1]) {
      await tester.enterText(find.byType(EditableText).at(field), _passphrase);
    }
    await touch(find.text(create));
    await look('backup made');
    device.picks = () => device.files.values.single;
    await touch(find.text(restoreBackup));
    await tester.enterText(find.byType(EditableText), 'x');
    await tester.pumpAndSettle();
    await touch(find.text(restore));
    await look('restore');
    await tester.enterText(find.byType(EditableText), _passphrase);
    await tester.pumpAndSettle();
    await touch(find.text(restore));
    await look('restored');
    await back();
    await touch(find.text(erase));
    await look('delete everything?');
    await touch(find.text(keep));
  }

  for (final MapEntry(key: language, value: words) in _words.entries) {
    testWidgets('$language: every page fits a small phone at 200%', (
      tester,
    ) async {
      final device = await openApp(
        tester,
        device: FakeDevice(const {}),
        size: const Size(320, 568),
        languages: [Locale(language)],
        textScale: 2,
        coins: _longest,
      );
      await visit(tester, device, words, (page) async {
        expect(tester.takeException(), isNull, reason: page);
        // Nothing is cut at the sides and no word is broken in two.
        for (final text in find.byType(RichText).evaluate()) {
          final paragraph = text.renderObject! as RenderParagraph;
          final width = paragraph.size.width;
          // As it is seen: a picture to share is shown smaller than it is.
          final left = paragraph.localToGlobal(Offset.zero).dx;
          final right = paragraph.localToGlobal(Offset(width, 0)).dx;
          final where = '$page: ${paragraph.text.toPlainText()}';
          expect(left, greaterThanOrEqualTo(-.5), reason: where);
          expect(right, lessThanOrEqualTo(320.5), reason: where);
          // A line of Chinese breaks after any character, whatever width the
          // engine says that it needs.
          if (_letter.hasMatch(paragraph.text.toPlainText())) {
            expect(
              paragraph.getMinIntrinsicWidth(double.infinity),
              lessThanOrEqualTo(width + .5),
              reason: where,
            );
          }
        }
      });
    });

    testWidgets('$language: every page can be used with a screen reader', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final device = await openApp(
        tester,
        device: FakeDevice(const {}),
        languages: [Locale(language)],
        coins: _longest,
      );
      await visit(tester, device, words, (page) async {
        final edges = [
          for (final element in find.byType(Scrollable).evaluate())
            if (element.renderObject case final RenderBox box)
              for (final y in [0.0, box.size.height])
                box.localToGlobal(Offset(0, y)).dy,
        ];
        await expectLater(
          tester,
          meetsGuideline(_TapTargets(edges)),
          reason: page,
        );
        await expectLater(
          tester,
          meetsGuideline(labeledTapTargetGuideline),
          reason: page,
        );
        // It is said when a page opens, or a blind person does not know that it
        // did.
        final names = find.semantics
            .byFlag(SemanticsFlag.namesRoute)
            .evaluate()
            .map((node) => node.label);
        final scrolled = tester
            .stateList<ScrollableState>(find.byType(Scrollable))
            .any((list) => list.position.pixels > 0);
        if (!scrolled) expect(names, isNotEmpty, reason: page);
        expect(names, everyElement(isNotEmpty), reason: page);
        expect(
          find.semantics.byFlag(SemanticsFlag.scopesRoute),
          findsAtLeast(1),
          reason: page,
        );
        // A field is one stop with a name, not two of which one has none.
        for (final field
            in find.semantics.byFlag(SemanticsFlag.isTextField).evaluate()) {
          expect(field.label, isNotEmpty, reason: page);
        }
      });
      semantics.dispose();
    });
  }

  testWidgets('fits a phone on its side and a tablet', (tester) async {
    for (final size in const [Size(844, 390), Size(1024, 1366)]) {
      final device = await openApp(
        tester,
        device: FakeDevice(const {}),
        size: size,
        coins: _longest,
      );
      await visit(
        tester,
        device,
        _words['pt']!,
        (page) async => expect(tester.takeException(), isNull, reason: page),
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a screen reader hears each line and each result', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openApp(
      tester,
      coins: const [
        LineValue.oldYin,
        LineValue.youngYang,
        LineValue.youngYin,
        LineValue.oldYang,
        LineValue.youngYang,
        LineValue.youngYang,
      ],
    );
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Lançar as moedas'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Linha 1, yin velho, muda'), findsOneWidget);
    expect(find.text('2 + 2 + 2 = 6, yin velho, muda'), findsOneWidget);
    await throwAll(tester);
    final heard = [
      for (final node in tester.semantics.simulatedAccessibilityTraversal())
        if (node.label.startsWith('Linha ')) node.label.substring(0, 7),
    ];
    expect(heard.take(6), [for (var n = 1; n <= 6; n++) 'Linha $n']);
    semantics.dispose();
  });

  testWidgets('a screen reader hears each coin that is turned', (tester) async {
    final semantics = tester.ensureSemantics();
    await openApp(
      tester,
      device: FakeDevice({'welcomed': true, 'realCoins': true}),
    );
    await press(tester, find.text('Começar'));
    final coin = find.semantics.byLabel('Moeda por indicar').first;
    expect(coin, isNot(isSemantics(isLiveRegion: true)));
    await tester.tap(find.bySemanticsLabel('Moeda por indicar').first);
    await tester.pumpAndSettle();
    expect(
      find.semantics.byLabel('Face com caracteres, yin, 2'),
      isSemantics(isLiveRegion: true),
    );
    semantics.dispose();
  });

  testWidgets('a screen reader says the Chinese in Chinese', (tester) async {
    final semantics = tester.ensureSemantics();
    await openApp(tester);
    for (final words in const [
      'Índice',
      'Os 64 hexagramas',
      '1, Vigor',
      'Ver o original chinês',
    ]) {
      await press(tester, find.textContaining(words).first);
    }
    final chinese = tester.getSemantics(find.text('乾：元，亨，利，貞。'));
    final [voice] = chinese.attributedLabel.attributes;
    expect((voice as LocaleStringAttribute).locale.toLanguageTag(), 'zh-Hant');
    semantics.dispose();
  });
}
