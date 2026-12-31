import 'package:flutter/widgets.dart';

/// The font families in `pubspec.yaml`.
abstract final class Fonts {
  /// EB Garamond, for reading.
  static const String serif = 'EB Garamond';

  /// LXGW WenKai TC, a Kai face, for the Chinese.
  static const String kai = 'WenKai';

  /// Noto Serif TC, a Song face, for the coins and what the Kai face lacks.
  static const String song = 'Noto Serif TC';

  /// Noto Sans Mongolian, for the Manchu on the coins.
  static const String manchu = 'Noto Sans Mongolian';
}

/// The colours of one sheet: paper by day or by night.
@immutable
final class Ink {
  const Ink._({
    required this.brightness,
    required this.paper,
    required this.fibre,
    required this.ink,
    required this.soft,
    required this.red,
    required this.green,
    required this.shadow,
    required this.farShadow,
  });

  /// Day paper, black ink.
  static const Ink day = Ink._(
    brightness: Brightness.light,
    paper: Color(0xFFF4EEE1),
    fibre: Color(0xFF7A6646),
    ink: Color(0xFF1B1917),
    soft: Color(0xFF665D50),
    red: Color(0xFFA62B1F),
    green: Color(0xFF3F6B57),
    shadow: Color(0x662A1D0C),
    farShadow: Color(0x292A1D0C),
  );

  /// Night paper, pale ink.
  static const Ink night = Ink._(
    brightness: Brightness.dark,
    paper: Color(0xFF16171A),
    fibre: Color(0xFFB9C0C8),
    ink: Color(0xFFEDE6D8),
    soft: Color(0xFFA8A296),
    red: Color(0xFFE8705C),
    green: Color(0xFF86B79F),
    // The brown of the day, 10 points lighter, or it could not be seen.
    shadow: Color(0x66523817),
    farShadow: Color(0x29523817),
  );

  /// Light for day, dark for night.
  final Brightness brightness;

  /// The sheet.
  final Color paper;

  /// The fibres in the sheet.
  final Color fibre;

  /// Text and stable lines.
  final Color ink;

  /// Text of less weight.
  final Color soft;

  /// Cinnabar: only for changing lines and the seal.
  final Color red;

  /// Mineral green: quiet accents.
  final Color green;

  /// The shadow of a coin on the paper.
  final Color shadow;

  /// The shadow of a coin high above the paper.
  final Color farShadow;

  /// The colours of the sheet around [context].
  static Ink of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<InkTheme>()!.ink;

  /// Text in the reading face.
  TextStyle text(
    double size, {
    Color? color,
    bool italic = false,
    bool strong = false,
    double height = 1.4,
  }) => TextStyle(
    fontFamily: Fonts.serif,
    fontFamilyFallback: const [Fonts.kai, Fonts.song],
    fontSize: size,
    height: height,
    color: color ?? ink,
    fontStyle: italic ? FontStyle.italic : FontStyle.normal,
    fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
    decoration: TextDecoration.none,
  );

  /// Chinese text.
  TextStyle chinese(double size, {Color? color, double height = 1.5}) =>
      TextStyle(
        fontFamily: Fonts.kai,
        fontFamilyFallback: const [Fonts.song],
        locale: _traditional,
        fontSize: size,
        height: height,
        color: color ?? ink,
        decoration: TextDecoration.none,
      );
}

const _traditional = Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant');

/// Chinese that a screen reader is to say in Chinese, if the phone has a voice
/// for it, and not in the language of the app.
TextSpan spokenChinese(String text) =>
    TextSpan(text: text, locale: _traditional);

/// Gives its [ink] to everything below.
class InkTheme extends InheritedWidget {
  /// Sets [ink] for [child].
  const InkTheme({required this.ink, required super.child, super.key});

  /// The colours.
  final Ink ink;

  @override
  bool updateShouldNotify(InkTheme old) => old.ink != ink;
}

/// Keeps short words joined by a hyphen, such as "lamentar-se", on one line.
String unbroken(String text) => text.replaceAllMapped(
  _shortTail,
  (match) => '${match[1]}\u2011${match[2]}',
);

final _shortTail = RegExp(r'(\p{L})-(\p{L}{1,4})(?!\p{L})', unicode: true);
