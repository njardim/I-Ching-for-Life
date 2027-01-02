import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';

import 'preview.dart';

/// The languages that users may see: those that are on and released.
List<Language> visibleLanguages(
  List<Language> all, {
  bool preview = isPreview,
}) => [
  for (final language in all)
    if (language.isOn && (preview || language.status == ContentStatus.released))
      language,
];

/// The editions that users may see, besides our own texts: those that are on and
/// released.
List<Edition> visibleEditions(
  List<Edition> all, {
  bool preview = isPreview,
}) => [
  for (final edition in all)
    if (edition.isOn && (preview || edition.status == ContentStatus.released))
      edition,
];

/// The edition to use: the one [chosen] in the settings, or null for ours.
Edition? chooseEdition(List<Edition> visible, String? chosen) =>
    visible.where((edition) => edition.id == chosen).firstOrNull;

/// The language to use: the one [chosen] in the settings, or the first of the
/// system's list that we have, or English, or the first while English is off.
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
    orElse: () => visible.isEmpty
        ? throw StateError('No language is released')
        : visible.first,
  );
}

/// The locale of a [language], always with its region.
Locale localeOf(Language language) => Locale(language.base, language.region);

/// The locale of a full [code], such as `en-GB`.
Locale localeOfCode(String code) {
  final [language, region] = code.split('-');
  return Locale(language, region);
}

/// The locale of the words of the edition in use among [texts], for a screen
/// reader. Null while they are ours, in the language of everything else.
Locale? localeOfEdition(Library texts) =>
    texts.edition == null ? null : localeOfCode(texts.renderingLanguage);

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
