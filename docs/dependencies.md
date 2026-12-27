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
| `lints` | The same rules without Flutter, for `iching_core` |
| `test` | Tests of `iching_core`, which must run without Flutter. It brings about 35 packages of its own, some with network code (`shelf`, `web_socket`), and none of them ships |

`tools/` uses the Python standard library only.

## Left out on purpose

- **`material_ui`.** Flutter's template adds it. The app has its own look (section 7), and
  Material brings American and Brazilian default texts that section 8 warns about. To be
  weighed again in Phase 2, when there are real screens.
- **Third-party GitHub Actions.** CI uses only `actions/checkout`, pinned to a commit.
