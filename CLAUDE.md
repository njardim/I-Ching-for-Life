# I Ching for Life

Offline I Ching app for Android and iOS, in Flutter. The full specification is
`docs/SPEC.md`: read the sections that touch your task before you start. Work phase
by phase (section 12), one pull request per unit of work, and stop at each gate.

## Working with the owner

Nuno reads European Portuguese. Chat and pull request descriptions in pt-PT; code,
comments and technical docs in English. Every pull request says what is done, what is
partial, what is missing, and gives one recommendation with its cost. Disagree once,
before writing the code. Never replace a requirement silently.

## Invariants (never bend; if a task conflicts with one, stop and ask)

1. **No network, ever, inside the app.** No analytics, crash reports, ads, remote
   config, remote fonts, purchases or review prompts.
2. **No data collection.** Readings leave the device only by Share or by a backup the
   user makes.
3. **The oracle is fair.** `Random.secure()` decides, at the moment of each throw.
   Nothing else influences it.
4. **Texts are faithful:** ours, or an old translation quoted word for word (SPEC 6.5). Nothing from
   ichingonline.net, Wilhelm/Baynes or Norton/Miller. Every text is traceable to `sources/`. Never
   quote a source from memory: open the file.
5. **No unvalidated language is visible to users.**
6. **Nothing manipulative.** No streaks, points, scarcity, rewards or nagging.
7. **One pure version of each language:** pt-PT, en-GB, es-ES and so on, always with the
   full code. Flutter's plain `pt` is Brazilian and plain `en` is American.
8. **Never claim to have verified what you did not run or read.** Cite the test, file or
   source.

## Commands

```bash
tools/install_flutter.sh                              # pinned SDK in ~/flutter-sdk
export PATH="$HOME/flutter-sdk/flutter/bin:$PATH"
flutter pub get
dart format app packages && flutter analyze
(cd app && flutter test)                              # one file: flutter test test/x_test.dart
(cd app && flutter test --update-goldens test/look_test.dart)  # after a wanted change of look
(cd packages/iching_core && dart test)                # the engine, section 3.5
(cd packages/iching_content && dart test)             # the texts: omens, words, basis
(cd packages/iching_journal && dart test)             # the journal: records, day count, search
python3 -m unittest discover -s tools/content         # content/classic.json is up to date
python3 -m unittest discover -s tools/legge           # content/legge against the scan
python3 -m unittest discover -s tools/wilhelm         # content/wilhelm, needs pdftotext
python3 -m unittest discover -s tools/source_compare  # checksums, table 3.4, report
python3 -m unittest discover -s tools/store           # the public pages
python3 -m unittest tools/test_checks.py
python3 tools/check_no_network.py                     # needs flutter on the PATH
(cd app && flutter build apk --release --dart-define=PREVIEW=true)  # needs the Android SDK
python3 tools/check_android_release.py app/build/app/outputs/flutter-apk/app-release.apk
```

`app/integration_test/` runs on emulated phones, with the real database and our Kotlin or Swift:
`.github/workflows/device.yml` and `ios.yml`, which also builds iOS, impossible on Linux. A Mac can
take hours to come, so push finished work.

## Where things are

- `app/` the app. Application ID `com.cristallumnis.iching`; its name only in
  `app/lib/app_name.dart`.
- `packages/iching_core` the reading engine, pure Dart: a casting gives a `Reading`. No texts in it.
- `content/` the texts, one folder per language or edition (`legge/`, `wilhelm/`), and for the
  checks `omens.json` and `lexicon/`. `classic.json` is generated. Users see only what
  `languages.json` and `editions.json` call `released`, and all of it with `PREVIEW=true`, which
  never goes to a store.
- `packages/iching_content` reads the texts; `lib/validation.dart` checks them.
- `packages/iching_journal` the saved readings, in SQLite. A published schema never changes: add
  a step to `lib/src/schema.dart` and a test file with `tool/write_test_file.dart`.
  `app/lib/journal.dart` is the only way the pages reach it.
- `docs/backup-format.md` the backup file, which Kotlin and Swift must make alike;
  `tools/backup/` has the example that both are tried with.
- `app/lib/paint/` draws paper, ink and coins; `app/lib/device.dart` is the only door to
  Kotlin and Swift. `app/tool/` draws the icons and the pictures for the stores,
  `tools/fonts/` and `tools/sounds/` make the fonts and sounds.
- `sources/` the books, never edited; provenance in `sources/README.md`.
- `docs/source-comparison.md` **corrections the Chinese text needs before use.**
- `docs/plan.md` subjects to come back to. `docs/publicar.md` how the owner publishes a version.
- `store/` the texts that the stores show; `docs/app-review-notes.md` the case for Apple.
- `docs/decisions.md`, `docs/divergences.md`, `docs/glossary.md`, `docs/dependencies.md`,
  `docs/assets.md`: keep them current in the same pull request as the change.
