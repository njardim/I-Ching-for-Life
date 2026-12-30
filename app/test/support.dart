import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iching/app.dart';
import 'package:iching/device.dart';
import 'package:iching/widgets/coin_table.dart';
import 'package:iching_core/iching_core.dart';

/// A phone that remembers what the app asked of it.
class FakeDevice implements Device {
  FakeDevice([this.saved = const {'welcomed': true}]) {
    saved = {...saved};
  }

  Map<String, Object?> saved;
  final List<Sound> played = [];
  final StreamController<void> shaker = StreamController.broadcast();

  @override
  Future<Map<String, Object?>> loadSettings() async => saved;

  @override
  Future<void> saveSetting(String key, Object? value) async =>
      saved[key] = value;

  /// Where the journal is. The test deletes it at the end.
  late final Directory folder = () {
    final folder = Directory.systemTemp.createTempSync('iching');
    addTearDown(() => folder.deleteSync(recursive: true));
    return folder;
  }();

  @override
  Future<String> journalFolder() async => folder.path;

  /// What was given to other apps: a [String] or a [Uint8List].
  final List<Object> shared = [];

  @override
  Future<void> shareText(String text) async => shared.add(text);

  @override
  Future<void> shareImage(Uint8List png) async => shared.add(png);

  /// What the phone answers when asked for its owner, and the reasons given.
  FutureOr<Owner> Function() owner = () => Owner.here;
  final List<String> asked = [];

  @override
  Future<Owner> askForOwner(String reason) async {
    asked.add(reason);
    return owner();
  }

  int uncovered = 0;

  @override
  Future<void> uncover() async => uncovered++;

  @override
  void play(Sound sound) => played.add(sound);

  @override
  Stream<void> get shakes => shaker.stream;
}

/// The coins of a throw that gives each value, for a scripted casting.
const _coins = {
  LineValue.oldYin: '222',
  LineValue.youngYang: '223',
  LineValue.youngYin: '233',
  LineValue.oldYang: '333',
};

/// Coins that fall as [values] say, bottom line first.
VirtualCasting scripted(List<LineValue> values) => VirtualCasting.withSource(
  _Script([
    for (final value in values)
      for (final coin in _coins[value]!.split('')) coin == '3',
  ]),
);

class _Script implements Random {
  _Script(this._faces);

  final List<bool> _faces;
  int _next = 0;

  @override
  bool nextBool() => _faces[_next++];

  @override
  int nextInt(int max) => _faces[_next++] ? 1 : 0;

  @override
  double nextDouble() => throw UnsupportedError('not used');
}

/// Loads the fonts of the app, which tests do not load by themselves.
Future<void> loadFonts() async {
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest.cast<Map<String, Object?>>()) {
    final loader = FontLoader(family['family']! as String);
    for (final font
        in (family['fonts']! as List).cast<Map<String, Object?>>()) {
      loader.addFont(rootBundle.load(font['asset']! as String));
    }
    await loader.load();
  }
}

/// Opens the app on a phone of [size] with the texts in [languages].
Future<FakeDevice> openApp(
  WidgetTester tester, {
  FakeDevice? device,
  Size size = const Size(390, 844),
  List<Locale> languages = const [Locale('pt', 'PT')],
  double textScale = 1,
  List<LineValue>? coins,
  VirtualCasting Function()? newCasting,
  DateTime? now,
}) async {
  device ??= FakeDevice();
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  tester.platformDispatcher
    ..localesTestValue = languages
    ..textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final phone = device;
  final start = await tester.runAsync(() => Start.load(phone, preview: true));
  await tester.pumpWidget(
    RepaintBoundary(
      child: IChingApp(
        start!,
        now: () => now ?? DateTime(2026, 12, 27, 18),
        newCasting:
            newCasting ??
            (coins == null ? VirtualCasting.new : () => scripted(coins)),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return device;
}

/// Brings [finder] into view and touches it.
Future<void> press(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Goes back as the button of the phone does.
Future<void> goBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// Tells the app that it goes through [states], as Flutter does.
Future<void> changeLife(
  WidgetTester tester,
  List<AppLifecycleState> states,
) async {
  for (final state in states) {
    tester.binding.handleAppLifecycleStateChanged(state);
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

/// Puts the app out of sight.
Future<void> leaveApp(WidgetTester tester) => changeLife(tester, const [
  AppLifecycleState.inactive,
  AppLifecycleState.hidden,
  AppLifecycleState.paused,
]);

/// Brings the app back in front.
Future<void> returnToApp(WidgetTester tester) => changeLife(tester, const [
  AppLifecycleState.hidden,
  AppLifecycleState.inactive,
  AppLifecycleState.resumed,
]);

/// Throws the virtual coins six times.
Future<void> throwAll(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await press(tester, find.byType(CoinTable));
  }
}

/// Turns the coins on the screen until each line shows [lines]: 2 is reached
/// with one tap and 3 with two.
Future<void> enterRealCoins(WidgetTester tester, List<String> lines) async {
  for (final (index, line) in lines.indexed) {
    for (final face in line.split('')) {
      await tester.tap(find.bySemanticsLabel('Moeda por indicar').first);
      await tester.pumpAndSettle();
      if (face == '3') {
        await tester.tap(
          find.bySemanticsLabel('Face com caracteres, yin, 2').last,
        );
        await tester.pumpAndSettle();
      }
    }
    if (index < lines.length - 1) {
      await tester.tap(find.text('Linha seguinte'));
      await tester.pumpAndSettle();
    }
  }
}

/// Writes what is on the screen to [path], at twice its size.
Future<void> photograph(WidgetTester tester, String path) =>
    tester.runAsync(() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byType(RepaintBoundary).first,
      );
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(path).writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
    });
