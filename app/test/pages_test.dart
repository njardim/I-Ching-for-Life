import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iching/widgets/coin_table.dart';
import 'package:iching_core/iching_core.dart';

import 'support.dart';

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
    'Definições',
    'Acerca e privacidade',
    'Licenças',
    'Começar',
    'Ler',
    'As minhas moedas',
    'É uma leitura antiga',
  ],
  'en': [
    'Skip',
    'How to ask',
    'Contents',
    'The 64 hexagrams',
    'Learn',
    'Settings',
    'About and privacy',
    'Licences',
    'Begin',
    'Read',
    'My own coins',
    'This is an old reading',
  ],
};

void main() {
  setUpAll(loadFonts);

  /// Opens every page and calls [look] on each.
  Future<void> visit(
    WidgetTester tester,
    List<String> words,
    Future<void> Function(String page) look,
  ) async {
    final [
      skip,
      asking,
      contents,
      hexagrams,
      learn,
      settings,
      about,
      licences,
      begin,
      read,
      myCoins,
      old,
    ] = words;
    Future<void> press(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    await look('welcome');
    await press(find.text(skip));
    await look('ask');
    await press(find.text(asking));
    await look('asking');
    await back();
    await press(find.text(contents));
    await look('contents');
    await press(find.text(hexagrams));
    await look('hexagrams');
    await press(find.textContaining('60, '));
    await look('hexagram');
    await back();
    await back();
    for (final page in [learn, settings, about]) {
      await press(find.text(page));
      await look(page);
      if (page == about) {
        await press(find.text(licences));
        await look('licences');
        await back();
      }
      await back();
    }
    await back();

    await press(find.text(begin));
    await look('cast');
    for (var i = 0; i < 6; i++) {
      await press(find.byType(CoinTable));
    }
    await look('cast, six lines');
    await press(find.text(read));
    await look('reading');
    await back();
    await look('leave?');
    await tester.tap(find.textContaining(RegExp(r'^(Deixar|Leave)$')));
    await tester.pumpAndSettle();

    await press(find.text(myCoins));
    await press(find.text(begin));
    await press(find.text(old));
    await look('real coins');
  }

  for (final MapEntry(key: language, value: words) in _words.entries) {
    testWidgets('$language: every page fits a small phone at 200%', (
      tester,
    ) async {
      await openApp(
        tester,
        device: FakeDevice(const {}),
        size: const Size(320, 568),
        languages: [Locale(language)],
        textScale: 2,
        coins: _longest,
      );
      await visit(tester, words, (page) async {
        expect(tester.takeException(), isNull, reason: page);
        // Nothing is cut at the sides and no word is broken in two.
        for (final text in find.byType(RichText).evaluate()) {
          final paragraph = text.renderObject! as RenderParagraph;
          final left = paragraph.localToGlobal(Offset.zero).dx;
          final width = paragraph.size.width;
          final where = '$page: ${paragraph.text.toPlainText()}';
          expect(left, greaterThanOrEqualTo(-.5), reason: where);
          expect(left + width, lessThanOrEqualTo(320.5), reason: where);
          expect(
            paragraph.getMinIntrinsicWidth(double.infinity),
            lessThanOrEqualTo(width + .5),
            reason: where,
          );
        }
      });
    });

    testWidgets('$language: every page can be used with a screen reader', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await openApp(
        tester,
        device: FakeDevice(const {}),
        languages: [Locale(language)],
        coins: _longest,
      );
      await visit(tester, words, (page) async {
        await expectLater(
          tester,
          meetsGuideline(androidTapTargetGuideline),
          reason: page,
        );
        await expectLater(
          tester,
          meetsGuideline(labeledTapTargetGuideline),
          reason: page,
        );
      });
      semantics.dispose();
    });
  }

  testWidgets('fits a phone on its side and a tablet', (tester) async {
    for (final size in const [Size(844, 390), Size(1024, 1366)]) {
      await openApp(
        tester,
        device: FakeDevice(const {}),
        size: size,
        coins: _longest,
      );
      await visit(
        tester,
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
    semantics.dispose();
  });
}
