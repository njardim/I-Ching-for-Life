import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';

/// Whether this build shows languages that are not released yet. For versions
/// the owner tests, never for a store:
/// `flutter build apk --release --dart-define=PREVIEW=true`.
const bool isPreview = bool.fromEnvironment('PREVIEW');

/// The languages that users may see.
List<Language> visibleLanguages(
  List<Language> all, {
  bool preview = isPreview,
}) => [
  for (final language in all)
    if (preview || language.status == ContentStatus.released) language,
];

/// The language to use: the one [chosen] in the settings, or the first of the
/// system's list that we have, or English.
///
/// A language is matched by its name alone, so that every setting of it gets our
/// one version: a phone in pt-BR gets pt-PT, and one in en-US gets en-GB.
Language chooseLanguage(
  List<Language> visible,
  List<Locale> system, {
  String? chosen,
}) {
  for (final language in visible) {
    if (language.code == chosen) return language;
  }
  for (final locale in system) {
    for (final language in visible) {
      if (language.base == locale.languageCode) return language;
    }
  }
  return visible.firstWhere(
    (language) => language.base == 'en',
    orElse: () => throw StateError('No language is released'),
  );
}

/// The locale of a [language], always with its region.
Locale localeOf(Language language) => Locale(language.base, language.region);

/// The texts of the language in use, for everything below.
class Texts extends InheritedWidget {
  /// Gives [library] to [child].
  const Texts({required this.library, required super.child, super.key});

  /// The texts.
  final Library library;

  /// The texts around [context].
  static Library of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Texts>()!.library;

  @override
  bool updateShouldNotify(Texts old) => old.library != library;
}

/// Gives Flutter's own widgets our words, so that no button of the framework
/// ever speaks American English or Brazilian Portuguese.
class FrameworkWordsDelegate
    extends LocalizationsDelegate<WidgetsLocalizations> {
  /// Words from [phrases].
  const FrameworkWordsDelegate(this.phrases);

  /// The interface in the language in use.
  final Phrases phrases;

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<WidgetsLocalizations> load(Locale locale) =>
      SynchronousFuture(_FrameworkWords(phrases));

  @override
  bool shouldReload(FrameworkWordsDelegate old) => old.phrases != phrases;
}

class _FrameworkWords extends WidgetsLocalizations {
  _FrameworkWords(this._phrases);

  final Phrases _phrases;

  @override
  TextDirection get textDirection => TextDirection.ltr;

  @override
  String get copyButtonLabel => _phrases(Phrase.copy);
  @override
  String get cutButtonLabel => _phrases(Phrase.cut);
  @override
  String get pasteButtonLabel => _phrases(Phrase.paste);
  @override
  String get selectAllButtonLabel => _phrases(Phrase.selectAll);
  @override
  String get lookUpButtonLabel => _phrases(Phrase.lookUp);
  @override
  String get searchWebButtonLabel => _phrases(Phrase.searchWeb);
  @override
  String get shareButtonLabel => _phrases(Phrase.share);
  @override
  String get radioButtonUnselectedLabel => _phrases(Phrase.unselected);
  @override
  String get reorderItemToStart => _phrases(Phrase.moveToStart);
  @override
  String get reorderItemToEnd => _phrases(Phrase.moveToEnd);
  @override
  String get reorderItemUp => _phrases(Phrase.moveUp);
  @override
  String get reorderItemDown => _phrases(Phrase.moveDown);
  @override
  String get reorderItemLeft => _phrases(Phrase.moveLeft);
  @override
  String get reorderItemRight => _phrases(Phrase.moveRight);
}
