import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';
import 'package:iching_core/iching_core.dart';
import 'package:iching_journal/iching_journal.dart';

import 'app_name.dart';
import 'backup.dart';
import 'device.dart';
import 'journal.dart';
import 'language.dart';
import 'preview.dart';
import 'lock.dart';
import 'screens/ask.dart';
import 'screens/pages.dart';
import 'settings.dart';
import 'theme.dart';
import 'widgets/sheet.dart';

/// What the pages need besides texts and colours.
class AppScope extends InheritedNotifier<Settings> {
  /// Gives these to [child], and rebuilds who uses them when a setting changes.
  const AppScope({
    required Settings settings,
    required this.device,
    required this.journal,
    required this.lock,
    required this.languages,
    required this.editions,
    required this.loadTexts,
    required this.now,
    required this.newCasting,
    required super.child,
    super.key,
  }) : super(notifier: settings);

  /// The phone.
  final Device device;

  /// The saved readings.
  final JournalBook journal;

  /// What keeps the app closed.
  final AppLock lock;

  /// The languages that users may see.
  final List<Language> languages;

  /// What users may read in place of our texts of the hexagrams.
  final List<Edition> editions;

  /// Reads our texts in one of the [languages].
  final Future<Library> Function(Language language) loadTexts;

  /// The clock.
  final DateTime Function() now;

  /// Starts a virtual casting.
  final VirtualCasting Function() newCasting;

  /// What the user chose.
  Settings get settings => notifier!;

  /// The way to a backup and back.
  Backups get backups => Backups(device, journal, settings);

  /// The scope around [context]. With [listen] false, the caller is not built
  /// again when a setting changes.
  static AppScope of(BuildContext context, {bool listen = true}) => listen
      ? context.dependOnInheritedWidgetOfExactType<AppScope>()!
      : context.getInheritedWidgetOfExactType<AppScope>()!;
}

/// Everything read from the phone before the first page.
final class Start {
  Start._(
    this.device,
    this.settings,
    this.journal,
    this.languages,
    this.editions,
    this.library,
  );

  /// Reads the settings and the texts of the language to use.
  static Future<Start> load(
    Device device, {
    AssetBundle? bundle,
    bool preview = isPreview,
  }) async {
    Future<String> read(String path) => (bundle ?? rootBundle).loadString(
      'packages/iching_texts/$path',
      cache: false,
    );
    final settings = await Settings.load(device);
    final languages = visibleLanguages(
      await Library.languages(read),
      preview: preview,
    );
    final language = chooseLanguage(
      languages,
      WidgetsBinding.instance.platformDispatcher.locales,
      chosen: settings.language,
    );
    final editions = visibleEditions(
      await Library.editions(read),
      preview: preview,
    );
    return Start._(
      device,
      settings,
      await JournalBook.on(device),
      languages,
      editions,
      await Library.load(
        read,
        language,
        edition: chooseEdition(editions, settings.edition),
      ),
    ).._read = read;
  }

  /// The phone.
  final Device device;

  /// What the user chose.
  final Settings settings;

  /// The saved readings.
  final JournalBook journal;

  /// The languages that users may see.
  final List<Language> languages;

  /// What users may read in place of our texts of the hexagrams.
  final List<Edition> editions;

  /// The texts of the first language.
  final Library library;

  late final ReadContent _read;
}

/// The app.
class IChingApp extends StatefulWidget {
  /// The app, once [start] was read. Tests give their own [now] and
  /// [newCasting].
  const IChingApp(
    this.start, {
    this.now = DateTime.now,
    this.newCasting = VirtualCasting.new,
    super.key,
  });

  /// What was read from the phone.
  final Start start;

  /// The clock.
  final DateTime Function() now;

  /// Starts a virtual casting.
  final VirtualCasting Function() newCasting;

  @override
  State<IChingApp> createState() => _IChingAppState();
}

class _IChingAppState extends State<IChingApp> with WidgetsBindingObserver {
  late Library _library = widget.start.library;
  late final AppLock _lock;

  Settings get _settings => widget.start.settings;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _settings.addListener(_onSettings);
    _lock = AppLock(
      _settings,
      widget.start.device,
      () => _library.phrases(Phrase.unlockReason),
    );
    // After the first page is there, which must not wait for it.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => widget.start.journal.tidy(Moment(widget.now())),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _settings.removeListener(_onSettings);
    _lock.dispose();
    super.dispose();
  }

  @override
  void didChangeLocales(List<Locale>? locales) => _onSettings();

  void _onSettings() {
    setState(() {});
    unawaited(_useTexts());
  }

  /// Reads the texts again if the user, or the phone, now wants others.
  Future<void> _useTexts() async {
    (Language, Edition?) wanted() => (
      chooseLanguage(
        widget.start.languages,
        WidgetsBinding.instance.platformDispatcher.locales,
        chosen: _settings.language,
      ),
      chooseEdition(widget.start.editions, _settings.edition),
    );
    final (language, edition) = wanted();
    if (language.code == _library.language.code &&
        edition?.id == _library.edition?.id) {
      return;
    }
    final library = await _loadTexts(language, edition);
    // Only if nobody changed it again meanwhile.
    if (mounted && wanted() == (language, edition)) {
      setState(() => _library = library);
    }
  }

  Future<Library> _loadTexts(Language language, [Edition? edition]) =>
      Library.load(widget.start._read, language, edition: edition);

  @override
  Widget build(BuildContext context) {
    final night = switch (_settings.paper) {
      PaperChoice.day => false,
      PaperChoice.night => true,
      PaperChoice.system =>
        MediaQuery.platformBrightnessOf(context) == Brightness.dark,
    };
    final ink = night ? Ink.night : Ink.day;
    final locale = localeOf(_library.language);
    return AppScope(
      settings: _settings,
      device: widget.start.device,
      journal: widget.start.journal,
      lock: _lock,
      languages: widget.start.languages,
      editions: widget.start.editions,
      loadTexts: _loadTexts,
      now: widget.now,
      newCasting: widget.newCasting,
      child: Texts(
        library: _library,
        child: InkTheme(
          ink: ink,
          child: WidgetsApp(
            title: appName,
            color: ink.paper,
            debugShowCheckedModeBanner: false,
            locale: locale,
            supportedLocales: [locale],
            localizationsDelegates: [FrameworkWordsDelegate(_library.phrases)],
            textStyle: ink.text(18),
            pageRouteBuilder: <T>(settings, builder) =>
                SheetRoute<T>(builder, settings: settings),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: _settings.textSize.on(
                  MediaQuery.textScalerOf(context),
                ),
              ),
              child: PaperMill(child: LockedDoor(child: child!)),
            ),
            home: _settings.welcomed
                ? const AskScreen()
                : WelcomeScreen(onDone: () => _settings.welcomed = true),
          ),
        ),
      ),
    );
  }
}
