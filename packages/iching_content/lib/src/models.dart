import 'package:meta/meta.dart';

/// JSON object, as decoded.
typedef Json = Map<String, Object?>;

/// How far a text has come. Users see only [released] ones.
enum ContentStatus {
  /// Written, not checked.
  draft,

  /// The automatic checks and the independent back-translation passed.
  checked,

  /// A native reader approved it.
  reviewed,

  /// Visible to users.
  released,
}

/// A language the app has texts for.
@immutable
final class Language {
  /// A language and its state.
  const Language(this.code, this.name, this.status);

  /// Reads one entry of `languages.json`.
  factory Language.fromJson(Json json) => Language(
    json['code']! as String,
    json['name']! as String,
    ContentStatus.values.byName(json['status']! as String),
  );

  /// Its full code, always with the region: `pt-PT`, never `pt`.
  final String code;

  /// Its own name for itself.
  final String name;

  /// Whether users may see it.
  final ContentStatus status;

  /// The language alone: `pt`.
  String get base => code.split('-').first;

  /// The region: `PT`.
  String get region => code.split('-').last;
}

/// The Chinese of one hexagram, from `classic.json`.
@immutable
final class ClassicHexagram {
  /// Reads one entry of `classic.json`.
  ClassicHexagram.fromJson(this.json)
    : judgement = json['judgement']! as String,
      image = json['image']! as String,
      lines = List.unmodifiable((json['lines']! as List).cast<String>()),
      allLines = json['allLines'] as String?;

  /// What it was read from.
  final Json json;

  /// 卦辭.
  final String judgement;

  /// 大象.
  final String image;

  /// 爻辭, from the bottom line to the top one.
  final List<String> lines;

  /// 用九 or 用六. Only hexagrams 1 and 2 have it.
  final String? allLines;
}

/// A paragraph of interpretation and the sources it rests on.
@immutable
final class Explained {
  /// A paragraph with its [basis].
  const Explained(this.text, this.basis);

  /// Reads `{"text": …, "basis": […]}`.
  Explained.fromJson(Json json)
    : text = json['text']! as String,
      basis = List.unmodifiable((json['basis']! as List).cast<String>());

  /// The paragraph.
  final String text;

  /// Where it comes from, such as `zh:60.6` or `wilhelm:60.6`.
  final List<String> basis;
}

/// The statement of a line in one language.
@immutable
final class LineText {
  /// Reads `{"rendering": …, "essence": …}`.
  LineText.fromJson(Json json)
    : rendering = json['rendering']! as String,
      essence = Explained.fromJson(json['essence']! as Json);

  /// What the Chinese says, no more and no less.
  final String rendering;

  /// What it means for the reader.
  final Explained essence;
}

/// One hexagram in one language.
@immutable
final class HexagramText {
  /// Reads a file of `hexagrams/`.
  HexagramText.fromJson(this.json)
    : number = json['number']! as int,
      language = json['language']! as String,
      status = ContentStatus.values.byName(json['status']! as String),
      name = json['name']! as String,
      judgement = json['judgement']! as String,
      image = json['image']! as String,
      essence = Explained.fromJson(json['essence']! as Json),
      reading = List.unmodifiable([
        for (final part in json['reading']! as List)
          Explained.fromJson(part as Json),
      ]),
      questions = List.unmodifiable(
        (json['questions']! as List).cast<String>(),
      ),
      lines = List.unmodifiable([
        for (final line in json['lines']! as List)
          LineText.fromJson(line as Json),
      ]),
      allLines = switch (json['allLines']) {
        final Json all => LineText.fromJson(all),
        _ => null,
      };

  /// What it was read from.
  final Json json;

  /// 1 to 64.
  final int number;

  /// The full code of the language.
  final String language;

  /// How far this text has come.
  final ContentStatus status;

  /// Its name.
  final String name;

  /// The rendering of the judgement.
  final String judgement;

  /// The rendering of the image.
  final String image;

  /// The light layer: 40 to 70 words.
  final Explained essence;

  /// The deep layer, in paragraphs: 150 to 200 words together.
  final List<Explained> reading;

  /// Three questions for the reader.
  final List<String> questions;

  /// The six lines, from the bottom to the top.
  final List<LineText> lines;

  /// The special statement of hexagrams 1 and 2.
  final LineText? allLines;
}

/// One trigram in one language.
@immutable
final class TrigramText {
  /// Reads one entry of `trigrams.json`.
  TrigramText.fromJson(this.json)
    : name = json['name']! as String,
      image = json['image']! as String,
      quality = json['quality']! as String,
      lower = json['lower']! as String,
      upper = json['upper']! as String,
      basis = List.unmodifiable((json['basis']! as List).cast<String>());

  /// What it was read from.
  final Json json;

  /// Its name.
  final String name;

  /// What it stands for in nature.
  final String image;

  /// Its quality.
  final String quality;

  /// What it means as lines 1 to 3.
  final String lower;

  /// What it means as lines 4 to 6.
  final String upper;

  /// Where this comes from.
  final List<String> basis;
}

/// A titled section of a page such as Learn or About.
@immutable
final class PageSection {
  /// Reads `{"title": …, "text": […]}`, with a `"figure"` if it has one, a
  /// `"part"` if one begins with it and a `"basis"` if it teaches something.
  PageSection.fromJson(Json json)
    : part = json['part'] as String?,
      title = json['title']! as String,
      paragraphs = List.unmodifiable((json['text']! as List).cast<String>()),
      figure = switch (json['figure']) {
        null => null,
        final name => PageFigure.values.byName(name as String),
      },
      basis = List.unmodifiable(
        (json['basis'] as List? ?? const []).cast<String>(),
      );

  /// The title of the part of the page that begins with this section.
  final String? part;

  /// Its title.
  final String title;

  /// Its paragraphs.
  final List<String> paragraphs;

  /// What the app draws after them.
  final PageFigure? figure;

  /// Where it comes from. Only the sections of Learn have it.
  final List<String> basis;
}

/// A drawing that explains a [PageSection].
enum PageFigure {
  /// The two sides of a coin, with what each one counts.
  coinSides,

  /// The four sums of three coins and the line that each one gives.
  lineValues,

  /// The eight trigrams, with what each one stands for.
  trigrams,

  /// The six places of a hexagram, numbered, with every line in its own.
  linePlaces,
}
