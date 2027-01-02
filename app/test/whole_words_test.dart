import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iching/theme.dart';
import 'package:iching/widgets/rendering_text.dart';

import 'support.dart';

/// Letters at 130% as Android 14 and later make them: the small ones grow by
/// that much, and those of 30 or more not at all.
class _AsAndroid extends TextScaler {
  const _AsAndroid();

  @override
  double scale(double fontSize) => switch (fontSize) {
    <= 18 => fontSize * 1.3,
    >= 30 => fontSize,
    _ => 23.4 + (fontSize - 18) * (30 - 23.4) / (30 - 18),
  };

  @override
  // Every scaler still has to answer this.
  // ignore: deprecated_member_use
  double get textScaleFactor => 1.3;
}

void main() {
  setUpAll(loadFonts);

  testWidgets('no word is broken, however the phone enlarges letters', (
    tester,
  ) async {
    for (final scaler in const [
      TextScaler.noScaling,
      TextScaler.linear(1.4),
      _AsAndroid(),
    ]) {
      for (final bold in [false, true]) {
        for (var width = 90.0; width <= 260; width += 5) {
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(textScaler: scaler, boldText: bold),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Center(
                  child: SizedBox(
                    width: width,
                    child: WholeWords('Contentamento', Ink.day.text(37)),
                  ),
                ),
              ),
            ),
          );
          final name = tester.renderObject<RenderParagraph>(
            find.byType(RichText),
          );
          expect(
            name.getMinIntrinsicWidth(double.infinity),
            lessThanOrEqualTo(name.size.width),
            reason: '$scaler, bold: $bold, $width',
          );
        }
      }
    }
  });
}
