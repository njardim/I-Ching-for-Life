// Draws the pictures that the stores ask for, in every language, from the app
// itself and with the captions of `store/`:
//
//     cd app && flutter test tool/draw_store_test.dart
//
// They go to `app/build/store/`. `docs/respostas-das-lojas.md` says where each
// one is used. Those of the front page on GitHub go to `docs/front-page/`, and
// can be drawn alone with `--name GitHub`. It is written as a test only because
// that is how Flutter draws without a phone.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iching/app_name.dart';
import 'package:iching/journal.dart';
import 'package:iching/paint/brush.dart';
import 'package:iching/paint/paper.dart';
import 'package:iching/theme.dart';
import 'package:iching/widgets/coin_table.dart';
import 'package:iching/widgets/figures.dart';
import 'package:iching_content/iching_content.dart';
import 'package:iching_core/iching_core.dart';
import 'package:iching_journal/iching_journal.dart';

import '../test/support.dart';
import 'png.dart';

/// A picture for one kind of device: its [size] in pixels, how many points
/// [wide] the app is in it, and its margins as parts of the width.
typedef _Format = ({Size size, double wide, double side, double top});

/// Where the pictures for the stores go.
const _folder = 'build/store';

/// The sizes of `docs/respostas-das-lojas.md`.
const Map<String, _Format> _formats = {
  'iphone': (size: Size(1320, 2868), wide: 390, side: .085, top: .36),
  'ipad': (size: Size(2064, 2752), wide: 680, side: .09, top: .2),
  'android-phone': (size: Size(1080, 1920), wide: 390, side: .12, top: .3),
  'android-tablet': (size: Size(1440, 2560), wide: 680, side: .09, top: .24),
  // Half of an iPhone, which is enough for three in a row.
  _gitHub: (size: Size(660, 1434), wide: 390, side: .085, top: .36),
};

/// The front page on GitHub, `README.md`, which is only in English.
const _gitHub = 'GitHub';
const _gitHubLanguage = 'en-GB';
const _gitHubFolder = '../docs/front-page';

/// Hexagram 61 with line 2 changing: the crane that calls from the shade.
const _crane = [
  LineValue.youngYang,
  LineValue.oldYang,
  LineValue.youngYin,
  LineValue.youngYin,
  LineValue.youngYang,
  LineValue.youngYang,
];

/// Nobody's journal: questions that anyone could ask.
const Map<String, List<String>> _questions = {
  'pt-PT': [
    'O que devo ver nesta mudança de casa?',
    'O que pede este projeto de mim?',
    'Como estar perto do meu irmão agora?',
    'O que acontece se eu esperar?',
  ],
  'en-GB': [
    'What should I see in this move to a new house?',
    'What does this project ask of me?',
    'How can I be close to my brother now?',
    'What happens if I wait?',
  ],
};

void main() {
  setUpAll(loadFonts);

  final languages = [
    for (final language in jsonDecode(
      File('../content/languages.json').readAsStringSync(),
    ) as List)
      (language as Json)['code']! as String,
  ];

  for (final code in languages) {
    final captions = File('../store/$code/captions.txt')
        .readAsStringSync()
        .trim()
        .split('\n');
    final interface = jsonDecode(
      File('../content/$code/interface.json').readAsStringSync(),
    ) as Json;
    String say(Phrase phrase) =>
        (interface['phrases']! as Json)[phrase.name]! as String;
    Finder words(Phrase phrase) => find.text(say(phrase));
    final learn =
        (jsonDecode(File('../content/$code/pages.json').readAsStringSync())
                as Json)['learn']!
            as List;
    final [language, country] = code.split('-');

    for (final MapEntry(key: name, value: format) in _formats.entries) {
      if (name == _gitHub && code != _gitHubLanguage) continue;
      final folder = name == _gitHub ? _gitHubFolder : '$_folder/$code/$name';

      /// Opens the app in this language, in this size.
      Future<void> open(WidgetTester tester, [FakeDevice? device]) => openApp(
        tester,
        device: device,
        size: _screen(format),
        languages: [Locale(language, country)],
        coins: _crane,
        now: DateTime(2027, 1, 12, 21, 40),
      );

      /// Draws what is on the screen with its caption, as picture [number].
      Future<void> draw(
        WidgetTester tester,
        int number, {
        Ink ink = Ink.day,
      }) async {
        await tester.runAsync(() async {
          final screen = tester.renderObject<RenderRepaintBoundary>(
            find.byType(RepaintBoundary).first,
          );
          final image = await screen.toImage(pixelRatio: _scale(format));
          final picture = await _picture(
            format.size,
            (canvas) =>
                _compose(canvas, format, image, captions[number - 1], ink),
          );
          await _write('$folder/$number.png', await opaquePng(picture));
          image.dispose();
          picture.dispose();
        });
      }

      testWidgets('$code, $name', (tester) async {
        // 1. The answer.
        await open(tester);
        await press(tester, words(Phrase.begin));
        await throwAll(tester);
        await press(tester, words(Phrase.read));
        await draw(tester, 1);

        // 2. The coins, after five throws.
        await tester.pumpWidget(const SizedBox());
        await open(tester);
        await press(tester, words(Phrase.begin));
        for (var i = 0; i < 5; i++) {
          await press(tester, find.byType(CoinTable));
        }
        await draw(tester, 2);

        // 3. A hexagram with its Chinese.
        await tester.pumpWidget(const SizedBox());
        await open(tester);
        await press(tester, words(Phrase.contents));
        await press(tester, words(Phrase.allHexagrams));
        final well = find.text(Hexagram.byNumber(48).chinese);
        await tester.scrollUntilVisible(
          well,
          400,
          scrollable: find.byType(Scrollable).last,
        );
        await press(tester, well);
        await press(tester, words(Phrase.showChinese).first);
        await _toTop(tester);
        await draw(tester, 3);

        // 4. Learn, the places of the lines.
        await tester.pumpWidget(const SizedBox());
        await open(tester);
        await press(tester, words(Phrase.contents));
        await press(tester, words(Phrase.learn));
        final places = learn.cast<Json>().firstWhere(
          (section) => section['figure'] == PageFigure.linePlaces.name,
        );
        await press(tester, find.text(places['title']! as String));
        await Scrollable.ensureVisible(
          tester.element(find.byType(LinePlaces)),
          alignment: .5,
        );
        await tester.pumpAndSettle();
        await draw(tester, 4);

        // 5. The journal.
        await tester.pumpWidget(const SizedBox());
        final device = FakeDevice();
        await tester.runAsync(() => _fill(device, code));
        await open(tester, device);
        await press(tester, words(Phrase.contents));
        await press(tester, words(Phrase.journal));
        await draw(tester, 5);

        // 6. The third page of the welcome, at night.
        await tester.pumpWidget(const SizedBox());
        await open(tester, FakeDevice({'paper': 'night'}));
        await press(tester, words(Phrase.next));
        await press(tester, words(Phrase.next));
        await draw(tester, 6, ink: Ink.night);
      });
    }

    testWidgets('$code, the feature graphic', (tester) async {
      final subtitle = File('../store/$code/subtitle.txt')
          .readAsStringSync()
          .trim();
      await tester.runAsync(() async {
        final picture = await _picture(
          const Size(1024, 500),
          (canvas) => _feature(canvas, subtitle, Ink.day),
        );
        await _write(
          '$_folder/$code/feature-graphic.png',
          await opaquePng(picture),
        );
      });
    });
  }

  testWidgets('the top of the page on GitHub, by day and by night', (
    tester,
  ) async {
    final subtitle = File('../store/$_gitHubLanguage/subtitle.txt')
        .readAsStringSync()
        .trim();
    await tester.runAsync(() async {
      for (final (name, ink) in [('day', Ink.day), ('night', Ink.night)]) {
        final picture = await _picture(
          const Size(2048, 1000),
          (canvas) => _feature(canvas..scale(2), subtitle, ink),
        );
        await _write('$_gitHubFolder/$name.png', await opaquePng(picture));
      }
    });
  });
}

/// How many pixels a point of the app takes in a picture of [format].
double _scale(_Format format) =>
    format.size.width * (1 - 2 * format.side) / format.wide;

/// The screen that the app is given, so that it fills its place.
Size _screen(_Format format) {
  final box = _place(format);
  return Size(format.wide, (box.height / _scale(format)).floorToDouble());
}

/// Where the app is drawn.
Rect _place(_Format format) {
  final Size(:width, :height) = format.size;
  final side = width * format.side;
  return Rect.fromLTRB(side, width * format.top, width - side, height - side);
}

/// Saves some readings on [device], in the days before the pictures.
Future<void> _fill(FakeDevice device, String code) async {
  final journal = await JournalBook.on(device);
  final texts = await Library.load(
    (path) => File('../content/$path').readAsString(),
    (await Library.languages((path) => File('../content/$path').readAsString()))
        .firstWhere((language) => language.code == code),
  );
  const tags = [
    {Tag.home, Tag.change},
    {Tag.business},
    {Tag.family},
    {Tag.decisions},
  ];
  const hexagrams = ['787887', '887877', '787877', '877787'];
  for (final (index, question) in _questions[code]!.indexed.toList().reversed) {
    final now = Moment(DateTime(2027, 1, 11 - 4 * index, 21, 5 + 7 * index));
    final number = journal.count(now);
    journal.save(
      Consultation(
        reading: Reading([
          for (final value in hexagrams[index].split(''))
            LineValue.fromNumber(int.parse(value)),
        ]),
        coins: Coins.virtual,
        moment: now,
        number: number,
      ),
      Remarks(question: question, tags: tags[index]),
      now: now,
      contentVersion: 'store',
      texts: texts,
    );
  }
}

/// Goes back to the top of the page.
Future<void> _toTop(WidgetTester tester) async {
  final page = tester.state<ScrollableState>(find.byType(Scrollable).last);
  page.position.jumpTo(0);
  await tester.pumpAndSettle();
}

Future<ui.Image> _picture(Size size, void Function(Canvas) paint) {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder));
  return recorder.endRecording().toImage(
    size.width.toInt(),
    size.height.toInt(),
  );
}

Future<void> _write(String path, List<int> bytes) async {
  final file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes);
}

/// Paper all over [size], as large as on a phone 390 points wide.
void _paper(Canvas canvas, Size size, Ink ink) {
  final scale = size.shortestSide / 390;
  canvas
    ..save()
    ..scale(scale);
  PaperPainter(ink.paper, ink.fibre).paint(canvas, size / scale);
  canvas.restore();
}

/// The [caption] over the [app], which has a thin frame of ink.
void _compose(
  Canvas canvas,
  _Format format,
  ui.Image app,
  String caption,
  Ink ink,
) {
  final size = format.size;
  _paper(canvas, size, ink);
  final box = _place(format);

  final text = _words(
    caption,
    ink.text(size.width * (format.wide > 600 ? .056 : .078), height: 1.15),
    size.width * .84,
  );
  text.paint(
    canvas,
    Offset((size.width - text.width) / 2, (box.top - text.height) / 2),
  );

  final edge = size.width * .008;
  final corner = Radius.circular(size.width * .06);
  final frame = RRect.fromRectAndRadius(box.inflate(edge), corner);
  canvas
    ..drawRRect(
      frame.shift(Offset(0, edge * 1.5)),
      Paint()
        ..color = ink.shadow
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, edge * 2.5),
    )
    ..drawRRect(frame, Paint()..color = ink.ink)
    ..clipRRect(RRect.fromRectAndRadius(box, corner - Radius.circular(edge)))
    ..drawImageRect(
      app,
      Offset.zero & Size(app.width.toDouble(), app.height.toDouble()),
      box,
      Paint()..filterQuality = FilterQuality.medium,
    );
}

/// [text] in the middle of at most [width]. If it needs more than one line, it
/// breaks at its comma, or else into lines of about the same length.
TextPainter _words(String text, TextStyle style, double width) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: width);
  int lines() => painter.computeLineMetrics().length;
  final least = lines();
  if (least > 1 && text.contains(', ')) {
    painter
      ..text = TextSpan(text: text.replaceFirst(', ', ',\n'), style: style)
      ..layout(maxWidth: width);
    if (lines() == least) return painter;
  }
  var narrower = width;
  while (narrower > width / 2) {
    painter.layout(maxWidth: narrower - width / 50);
    if (lines() > least) break;
    narrower -= width / 50;
  }
  return painter..layout(maxWidth: narrower);
}

/// The picture that Google puts at the top: the name and what it is, beside
/// the figure of hexagram 61.
void _feature(Canvas canvas, String subtitle, Ink ink) {
  const size = Size(1024, 500);
  _paper(canvas, size, ink);
  const lines = '110011';
  const width = 240.0;
  const height = 26.0;
  const left = 90.0;
  for (var i = 0; i < 6; i++) {
    final top = size.height - 118 - i * 48.0;
    Rect part(double from, double to) =>
        Rect.fromLTWH(left + width * from, top, width * (to - from), height);
    final color = i == 1 ? ink.red : ink.ink;
    if (lines[i] == '1') {
      paintStroke(canvas, part(0, 1), color, 3 + i * 5, dry: .5);
    } else {
      paintStroke(canvas, part(0, .43), color, 3 + i * 5, dry: .5);
      paintStroke(canvas, part(.57, 1), color, 4 + i * 5, dry: .5);
    }
  }
  final name = _words(appName, ink.text(74, height: 1.1), 600);
  final what = _words(subtitle, ink.text(35, color: ink.soft), 600);
  final top = (size.height - name.height - what.height - 14) / 2;
  const middle = 680.0;
  name.paint(canvas, Offset(middle - name.width / 2, top));
  what.paint(canvas, Offset(middle - what.width / 2, top + name.height + 14));
}
