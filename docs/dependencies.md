# Dependencies

As few as possible. Before adding one, write its row here: `tools/check_no_network.py`
fails in CI when a package ships without a row, direct or not.

## Ships in the app

| Package | Why | Licence | Maintained by | Network |
|---|---|---|---|---|
| `flutter` | The framework. 3.50.4, pinned in `tools/flutter_version.env` | BSD-3-Clause | Flutter team | Has classes that can open connections (`NetworkImage`). We do not use them, and the release build has no permission to |
| `sky_engine` | Part of Flutter: the engine and `dart:ui` | BSD-3-Clause | Flutter team | As above, through `dart:io` |
| `sqlite3` | The database of the journal, with SQLite 3.55.0 inside. One version of SQLite for the tests and for every phone: the journal cannot be made again. Its build downloads the library, see below | MIT; SQLite is in the public domain | Simon Binder | None in the app. Its code for the web, which we do not compile, can fetch files |
| `ffi` | Needed by `sqlite3`, to call C | BSD-3-Clause | Dart team | None. Uses `dart:io` to know the system it runs on |
| `path` | Needed by `sqlite3` | BSD-3-Clause | Dart team | None |
| `typed_data` | Needed by `sqlite3` | BSD-3-Clause | Dart team | None |
| `characters` | Needed by `flutter` | BSD-3-Clause | Dart team | None |
| `collection` | Needed by `flutter` | BSD-3-Clause | Dart team | None |
| `listen` | Needed by `flutter` | BSD-3-Clause | Flutter team | None |
| `material_color_utilities` | Needed by `flutter` | Apache-2.0 | Material team | None |
| `meta` | Needed by `flutter`, and by `iching_core` to keep the test-only constructor out of the app | BSD-3-Clause | Dart team | None |
| `vector_math` | Needed by `flutter` | BSD-3-Clause | Flutter team | None |

"None" was checked on 27 December 2026: the source of these versions imports neither
`dart:io` nor an HTTP package, except where the table says so. The SQLite library for Android asks
the system for files, memory and time, and for no function that opens a connection.

## Runs only while the app is built

`sqlite3` has a build script, and these packages come with it. The machine that builds the app runs
them; the app does not have them, which `tools/check_no_network.py --built` proves in CI from the
list of files that the compiler read.

The script downloads the SQLite library for each processor from the releases of the package on
GitHub and refuses a file whose SHA-256 is not the one written in the package, which
`pubspec.lock` fixes. The alternative is to build SQLite from source on every machine
(`source: source` in `pubspec.yaml`): it stays possible if that page ever goes away.

| Package | Why | Licence | Maintained by |
|---|---|---|---|
| `async` | Needed by `glob` and others below | BSD-3-Clause | Dart team |
| `code_assets` | Gives the library to the build | BSD-3-Clause | Dart team |
| `crypto` | Checks the SHA-256 | BSD-3-Clause | Dart team |
| `file` | Needed by `glob` | BSD-3-Clause | Dart team |
| `glob` | Needed by `native_toolchain_c` | BSD-3-Clause | Dart team |
| `hooks` | Runs the script | BSD-3-Clause | Dart team |
| `logging` | Needed by `native_toolchain_c` | BSD-3-Clause | Dart team |
| `native_toolchain_c` | Builds SQLite from source, which we do not ask for | BSD-3-Clause | Dart team |
| `platform` | Needed by `process` | BSD-3-Clause | Dart team |
| `process` | Needed by `native_toolchain_c` | BSD-3-Clause | Dart team |
| `pub_semver` | Needed by `hooks` | BSD-3-Clause | Dart team |
| `record_use` | Needed by `hooks` | BSD-3-Clause | Dart team |
| `source_span` | Needed by `yaml` | BSD-3-Clause | Dart team |
| `string_scanner` | Needed by `yaml` | BSD-3-Clause | Dart team |
| `term_glyph` | Needed by `source_span` | BSD-3-Clause | Dart team |
| `web` | Needed by `sqlite3` in a browser | BSD-3-Clause | Dart team |
| `yaml` | Needed by `hooks` | MIT | Dart team |

## Development only

| Package | Why |
|---|---|
| `flutter_test` | Tests. Part of Flutter |
| `integration_test` | The test that runs on a phone. Part of Flutter, which leaves it out of release builds |
| `flutter_lints` | Static analysis rules |
| `lints` | The same rules without Flutter, for the packages |
| `test` | Tests of the packages, which must run without Flutter. It brings about 35 packages of its own, some with network code (`shelf`, `web_socket`), and none of them ships |

`tools/` uses the Python standard library only, except `tools/fonts/build_fonts.py`, which needs
`fonttools` (MIT). It runs by hand, never in CI. `tools/wilhelm` reads the hidden text of the
scan with `pdftotext`, of poppler-utils (GPL-2.0 or later), which CI installs from Ubuntu. It is a
program that the check runs, not a library: nothing of it ships.

## Keeping them up to date

Dependabot (`.github/dependabot.yml`) opens one pull request a month for the Dart packages and one
for the actions, and one at once when a version we use has a known flaw. It changes `pubspec.lock`
and the `pubspec.yaml` files. The rest is for whoever takes the pull request:

- A package that is new here stops CI until its row is written above, with its licence and its
  network behaviour. One that is gone stops it until its row is deleted.
- For `sqlite3`, read what changed and correct the version of SQLite in the first table. The journal
  cannot be made again, so the checks of `device.yml` must have passed too.

Dependabot cannot do these, so somebody has to look:

- **Flutter**, which brings the engine and most of what ships. Its version is in
  `tools/flutter_version.env`, with the checksums, and in `pubspec.yaml`. Look at the
  [release notes](https://docs.flutter.dev/release/release-notes) before each version of the app.
- **Gradle, the Android plugin and the Kotlin plugin**, in `app/android`. They are the versions that
  Flutter 3.50.4 writes in a new app. It knows of no later Gradle or Kotlin, and does not fully
  support a later Android plugin (`gradle_utils.dart`, in its tools). So they change when Flutter
  does and not before.

## Left out on purpose

- **`material_ui` and `cupertino_ui`.** The app has its own look (section 7), and they bring
  American and Brazilian default texts that section 8 warns about. Weighed again in Phase 2 with
  real screens: `package:flutter/widgets.dart` was enough.
- **`flutter_localizations` and `intl`.** Our texts give the dates and the words of the system
  menus, in the exact standard of each language.
- **`shared_preferences`, an audio player and a shake detector.** About 250 lines of our own in
  Kotlin and Swift replace the three plugins and everything they depend on.
- **Third-party GitHub Actions.** The workflows use only GitHub's own `actions/checkout`,
  `actions/upload-artifact`, `actions/upload-pages-artifact`, `actions/deploy-pages` and
  `github/codeql-action`, each pinned to a commit.
