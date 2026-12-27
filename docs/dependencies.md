# Dependencies

As few as possible. Before adding one, write its row here: `tools/check_no_network.py`
fails in CI when a package ships without a row, direct or not.

## Ships in the app

| Package | Why | Licence | Maintained by | Network |
|---|---|---|---|---|
| `flutter` | The framework. 3.50.4, pinned in `tools/flutter_version.env` | BSD-3-Clause | Flutter team | Has classes that can open connections (`NetworkImage`). We do not use them, and the release build has no permission to |
| `sky_engine` | Part of Flutter: the engine and `dart:ui` | BSD-3-Clause | Flutter team | As above, through `dart:io` |
| `characters` | Needed by `flutter` | BSD-3-Clause | Dart team | None |
| `collection` | Needed by `flutter` | BSD-3-Clause | Dart team | None |
| `listen` | Needed by `flutter` | BSD-3-Clause | Flutter team | None |
| `material_color_utilities` | Needed by `flutter` | Apache-2.0 | Material team | None |
| `meta` | Needed by `flutter`, and by `iching_core` to keep the test-only constructor out of the app | BSD-3-Clause | Dart team | None |
| `vector_math` | Needed by `flutter` | BSD-3-Clause | Flutter team | None |

"None" was checked on 27 December 2026: the source of these versions imports neither
`dart:io` nor an HTTP package.

## Development only

| Package | Why |
|---|---|
| `flutter_test` | Tests. Part of Flutter |
| `flutter_lints` | Static analysis rules |
| `lints` | The same rules without Flutter, for `iching_core` and `iching_content` |
| `test` | Tests of `iching_core` and `iching_content`, which must run without Flutter. It brings about 35 packages of its own, some with network code (`shelf`, `web_socket`), and none of them ships |

`tools/` uses the Python standard library only, except `tools/fonts/build_fonts.py`, which needs
`fonttools` (MIT). It runs by hand, never in CI.

## Left out on purpose

- **`material_ui` and `cupertino_ui`.** The app has its own look (section 7), and they bring
  American and Brazilian default texts that section 8 warns about. Weighed again in Phase 2 with
  real screens: `package:flutter/widgets.dart` was enough.
- **`flutter_localizations` and `intl`.** Our texts give the dates and the words of the system
  menus, in the exact standard of each language.
- **`shared_preferences`, an audio player and a shake detector.** About 250 lines of our own in
  Kotlin and Swift replace the three plugins and everything they depend on.
- **Third-party GitHub Actions.** CI uses only GitHub's own `actions/checkout` and
  `actions/upload-artifact`, each pinned to a commit.
