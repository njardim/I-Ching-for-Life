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

/// A language the app has texts for. It is a module: see [isOn].
@immutable
final class Language {
  /// A language and its state.
  const Language(this.code, this.name, this.status, {this.isOn = true});

  /// Reads one entry of `languages.json`.
  factory Language.fromJson(Json json) => Language(
    json['code']! as String,
    json['name']! as String,
    ContentStatus.values.byName(json['status']! as String),
    isOn: json['on']! as bool,
  );

  /// Its full code, always with the region: `pt-PT`, never `pt`.
  final String code;

  /// Its own name for itself.
  final String name;

  /// Whether users may see it.
  final ContentStatus status;

  /// Whether the app offers it at all. Off, the app is as if it did not exist,
  /// in every build, and nothing else needs to change.
  final bool isOn;

  /// The language alone: `pt`.
  String get base => code.split('-').first;

  /// The region: `PT`.
  String get region => code.split('-').last;
}

/// A translation by somebody else, which the user may read in place of ours. It
/// is a module: see [isOn].
@immutable
final class Edition {
  /// An edition, how far it has come and the [languages] it is in.
  const Edition(this.id, this.status, this.languages, {this.isOn = true});

  /// Reads one entry of `editions.json`.
  factory Edition.fromJson(Json json) => Edition(
    json['id']! as String,
    ContentStatus.values.byName(json['status']! as String),
    List.unmodifiable((json['languages']! as List).cast<String>()),
    isOn: json['on']! as bool,
  );

  /// Its name for the settings, for the journal and for its folder: `legge`.
  final String id;

  /// Whether users may see it.
  final ContentStatus status;

  /// Whether the app offers it at all. Off, the app is as if it did not exist,
  /// in every build, and nothing else needs to change. Only the readings that
  /// were saved with its words keep them.
  final bool isOn;

  /// The full codes of the languages it is in. The first is the one it was
  /// written in, for the readers whose language is not among them.
  final List<String> languages;

  /// The language in which who reads [language] gets it.
  String languageFor(Language language) =>
      languages.contains(language.code) ? language.code : languages.first;
}

/// What the app says of an [Edition], in one of its own languages.
@immutable
final class EditionWords {
  /// Reads one entry of `editions.json` in the folder of a language.
  EditionWords.fromJson(this.id, Json json)
    : name = json['name']! as String,
      about = json['about']! as String;

  /// Which edition.
  final String id;

  /// Who wrote it and when.
  final String name;

  /// What it is, for who is choosing.
  final String about;
}

/// What the Chinese of one hexagram says, in the words of one translator.
///
/// In those of an [Edition], what stands between two `_` is in the other kind of
/// letter than the rest, as its author had it printed: `_Kh_ien`.
@immutable
final class Rendering {
  /// The words for each text of a hexagram.
  const Rendering({
    required this.judgement,
    required this.image,
    required this.lines,
    required this.allLines,
  });

  /// The judgement.
  final String judgement;

  /// The image.
  final String image;

  /// The six lines, from the bottom to the top.
  final List<String> lines;

  /// The special statement of hexagrams 1 and 2.
  final String? allLines;
}

/// One hexagram of an [Edition], word for word.
@immutable
final class EditionHexagram {
  /// Reads one entry of the file of an edition, which has its `"language"`.
  EditionHexagram.fromJson(this.json)
    : language = json['language']! as String,
      name = json['name']! as String,
      spelling = json['spelling'] as String?,
      rendering = Rendering(
        judgement: json['judgement']! as String,
        image: json['image']! as String,
        lines: List.unmodifiable((json['lines']! as List).cast<String>()),
        allLines: json['allLines'] as String?,
      );

  /// What it was read from.
  final Json json;

  /// The full code of its language.
  final String language;

  /// What the author calls it: in Legge, the Chinese name as he spells it.
  final String name;

  /// How the author spells the Chinese name, where [name] translates it.
  final String? spelling;

  /// What the Chinese says, for the author.
  final Rendering rendering;
}

/// One trigram of an [Edition], from the table of its author.
@immutable
final class EditionTrigram {
  /// Reads one entry of the file of an edition, which has its `"language"`.
  EditionTrigram.fromJson(this.json)
    : name = json['name']! as String,
      spelling = json['spelling'] as String?,
      image = json['image']! as String,
      quality = json['quality']! as String;

  /// What it was read from.
  final Json json;

  /// What the author calls it.
  final String name;

  /// How the author spells the Chinese name, where [name] translates it.
  final String? spelling;

  /// What it stands for in nature, for the author.
  final String image;

  /// Its quality, for the author.
  final String quality;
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

  /// What the Chinese says, for us.
  Rendering get rendering => Rendering(
    judgement: judgement,
    image: image,
    lines: [for (final line in lines) line.rendering],
    allLines: allLines?.rendering,
  );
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
  /// `"part"` if one begins with it, a `"basis"` if it teaches something,
  /// `"compared"` if it sets the translations of a line side by side and
  /// `"editions"` if it speaks of some.
  PageSection.fromJson(Json json)
    : part = json['part'] as String?,
      title = json['title']! as String,
      paragraphs = List.unmodifiable((json['text']! as List).cast<String>()),
      figure = switch (json['figure']) {
        null => null,
        final name => PageFigure.values.byName(name as String),
      },
      compared = switch (json['compared']) {
        final Json compared => ComparedLine.fromJson(compared),
        _ => null,
      },
      editions = List.unmodifiable(
        (json['editions'] as List? ?? const []).cast<String>(),
      ),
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

  /// A line that the app shows after them in every translation.
  final ComparedLine? compared;

  /// The `id` of each [Edition] it speaks of. The app shows it only while it
  /// offers all of them.
  final List<String> editions;

  /// Where it comes from. Only the pages that teach something have it.
  final List<String> basis;
}

/// One line of a hexagram in the words of each [Edition]. The Chinese and ours
/// are in every [Library], and those of an edition only while the user reads it.
@immutable
final class ComparedLine {
  /// Reads `{"line": "2.2", "words": {"legge": …}}`.
  factory ComparedLine.fromJson(Json json) {
    final [hexagram, line] = (json['line']! as String).split('.');
    return ComparedLine._(
      int.parse(hexagram),
      int.parse(line),
      (json['words']! as Json).cast<String, String>(),
    );
  }

  const ComparedLine._(this.hexagram, this.line, this.words);

  /// The number of the hexagram.
  final int hexagram;

  /// 1 to 6.
  final int line;

  /// The words of each edition, by its `id`.
  final Map<String, String> words;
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
