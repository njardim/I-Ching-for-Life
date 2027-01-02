import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iching/widgets/passage.dart';
import 'package:iching_core/iching_core.dart';

import 'support.dart';

/// The texts of the app with some modules, languages or editions, turned off in
/// `languages.json` and `editions.json`, and nothing else changed.
class _Without extends CachingAssetBundle {
  _Without(this.off);

  final Set<String> off;

  @override
  Future<ByteData> load(String key) => rootBundle.load(key);

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final text = await rootBundle.loadString(key, cache: cache);
    final name = switch (key) {
      'packages/iching_texts/languages.json' => 'code',
      'packages/iching_texts/editions.json' => 'id',
      _ => null,
    };
    if (name == null) return text;
    return jsonEncode([
      for (final module
          in (jsonDecode(text) as List).cast<Map<String, Object?>>())
        {...module, 'on': module['on'] == true && !off.contains(module[name])},
    ]);
  }
}

const _names = {
  'legge': 'James Legge, 1882',
  'wilhelm': 'Richard Wilhelm, 1924',
};

/// Every line changes, so that the reading has all its parts.
final _coins = List.filled(6, LineValue.oldYang);

void main() {
  setUpAll(loadFonts);

  Finder text(String words) => find.textContaining(words, findRichText: true);

  /// Opens every section of the page, so that all of it is built.
  Future<void> openAll(WidgetTester tester) async {
    final sections = find.byType(FoldingSection);
    for (var i = 0; i < sections.evaluate().length; i++) {
      await press(tester, sections.at(i));
    }
    expect(tester.takeException(), isNull);
  }

  for (final off in const [
    {'legge'},
    {'wilhelm'},
    {'legge', 'wilhelm'},
  ]) {
    testWidgets('the app works without ${off.join(' and ')}', (tester) async {
      await openApp(
        tester,
        // Who had chosen it gets ours.
        device: FakeDevice({'welcomed': true, 'edition': off.first}),
        size: const Size(390, 6000),
        bundle: _Without(off),
        coins: _coins,
      );
      await press(tester, find.text('Índice'));
      await press(tester, find.text('Os 64 hexagramas'));
      await press(tester, find.textContaining(RegExp('^1, ')));
      expect(find.text('Interpretação'), findsOneWidget);
      await openAll(tester);
      await goBack(tester);
      await goBack(tester);

      await press(tester, find.text('Definições'));
      for (final MapEntry(key: id, value: name) in _names.entries) {
        expect(find.text(name), off.contains(id) ? findsNothing : findsOne);
      }
      if (off.length == _names.length) {
        expect(find.text('Texto dos hexagramas'), findsNothing);
        expect(find.text('Comparar as traduções'), findsNothing);
      } else {
        await press(tester, find.text('Comparar as traduções'));
        for (final id in off) {
          expect(text(_names[id]!), findsNothing);
        }
        expect(find.text('O que aqui se vê'), findsNothing);
        expect(find.text('O nosso'), findsNWidgets(2));
        expect(
          find.text('De Wilhelm para inglês'),
          off.contains('wilhelm') ? findsNothing : findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await goBack(tester);
      }
      await goBack(tester);

      await press(tester, find.text('Aprender'));
      await openAll(tester);
      expect(
        find.text('Comparar as traduções'),
        off.length == _names.length ? findsNothing : findsOneWidget,
      );
      await goBack(tester);
      await goBack(tester);

      await press(tester, find.text('Começar'));
      await throwAll(tester);
      await press(tester, find.text('Ler'));
      await openAll(tester);
    });
  }

  testWidgets('a reading saved in the words of Legge keeps them without him', (
    tester,
  ) async {
    const size = Size(390, 3000);
    final phone = await openApp(
      tester,
      device: FakeDevice({'welcomed': true, 'edition': 'legge'}),
      size: size,
      coins: _coins,
    );
    await press(tester, find.text('Começar'));
    await throwAll(tester);
    await press(tester, find.text('Ler'));
    await press(tester, find.text('Guardar'));
    await press(tester, find.text('Guardar'));
    final words = text('Khien (represents) what is great');
    expect(words, findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await openApp(
      tester,
      device: phone,
      size: size,
      bundle: _Without(const {'legge'}),
    );
    await press(tester, find.text('Índice'));
    await press(tester, find.text('Diário'));
    await press(tester, find.textContaining(RegExp('^1, ')).first);
    expect(words, findsNothing);
    await press(tester, find.text('Ver o texto da altura'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();
    expect(words, findsOneWidget);
    expect(text('James Legge, 1882'), findsOneWidget);
  });

  for (final (off, begin, language) in const [
    ('pt-PT', 'Begin', 'en'),
    ('en-GB', 'Começar', 'pt'),
  ]) {
    testWidgets('the app works without $off, in $language', (tester) async {
      await openApp(
        tester,
        device: FakeDevice({'welcomed': true, 'language': off}),
        languages: [Locale(off.split('-').first)],
        bundle: _Without({off}),
      );
      expect(find.text(begin), findsOneWidget);
    });
  }
}
