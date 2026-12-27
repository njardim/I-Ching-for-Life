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
4. **Texts are ours and faithful.** Nothing from ichingonline.net, Wilhelm/Baynes or
   Norton/Miller. Every text is traceable to `sources/`. Never quote a source from
   memory: open the file.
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
(cd packages/iching_core && dart test)                # the engine, section 3.5
python3 -m unittest discover -s tools/source_compare  # checksums, table 3.4, report
python3 tools/source_compare/compare.py               # rewrite the comparison report
python3 -m unittest tools/test_checks.py
python3 tools/check_no_network.py                     # needs flutter on the PATH
(cd app && flutter build apk --release)               # needs the Android SDK
python3 tools/check_android_release.py app/build/app/outputs/flutter-apk/app-release.apk
```

iOS cannot be built on Linux. `.github/workflows/ios.yml` builds it on macOS when the app
changes; those minutes cost about ten times the Linux ones, so push finished work.

## Where things are

- `app/` the app. Application ID `com.cristallumnis.iching`; its name only in
  `app/lib/app_name.dart`.
- `packages/iching_core` the reading engine, pure Dart: `VirtualCasting` and `RealCasting`
  give a `Reading`. It holds no text to show; `Passage` only names which text prevails.
- `packages/iching_content` (Phase 2): not there yet.
- `sources/` the books, never edited; provenance in `sources/README.md`.
- `docs/source-comparison.md` **corrections the Chinese text needs before use.**
- `docs/decisions.md`, `docs/divergences.md`, `docs/dependencies.md`, `docs/assets.md`:
  keep them current in the same pull request as the change.
