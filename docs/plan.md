# Plan

Subjects to come back to, which belong to no phase of the specification. Remove an entry when it is
settled, and record the decision in `docs/decisions.md`.

## The colour of the hexagram lines at night

Raised by the owner on 2026-12-27: when no line changes, a page in the dark theme has only ivory and
the colour of the paper, and another tone could give it a finer touch. The owner saw the colours
below, chose to keep the ivory for now, and wants to return to this later.

| Name | Colour | Where it comes from | Contrast with the night paper `#16171A` |
|---|---|---|---|
| Ivory (*Marfim*), in use | `#EDE6D8` | `Ink.night.ink`, the same as the text | 14.4:1 |
| Bronze (*Bronze*) | `#D9B871` | The light of the yang side of the coins, in `app/lib/paint/coin.dart` | 9.4:1 |
| Old silk (*Seda antiga*) | `#DCCBA6` | A warm tone close to the ivory | 11.2:1 |
| Jade (*Jade*) | `#A6CDB6` | Lighter than the green of the links, `#86B79F` | 10.3:1 |

- The colour would touch only the stable lines in the dark theme. Changing lines stay in cinnabar,
  `#E8705C`, with their marks.
- To apply one: give `Ink` a colour for lines and use it in `_LinePainter`, in
  `app/lib/widgets/hexagram.dart`. Decide then whether `SmallHexagram` follows.
- The proposal was bronze: it ties the lines to the coins that made them and adds no new colour.
- The pictures are in the project files, folder `fase-2/cores-das-linhas/`.

## What to tell Apple about SQLite

Found on 2026-12-27, to settle before the first upload to App Store Connect (Phase 5). The iOS
library of `package:sqlite3` names `stat`, `fstat`, `lstat`, `statfs` and `fstatfs`, which Apple
counts among the APIs that need a reason.

- For the first three the privacy manifest declares `C617.1`, about files inside the app.
- For the last two, which Apple files under disk space, no reason on Apple's list seems to fit:
  SQLite asks what kind of disk the file is on, not how much space is left. An Apple engineer
  answered this in <https://developer.apple.com/forums/thread/861564>, but we could read only the
  question. Read the answer there and declare what it says.

## Which versions of Android

Decided by the owner on 2026-12-30: the app supports the versions of Android that Google still
supports, which today are 14 and later (`docs/decisions.md`). Look again before the first publication
and before each new version: when Google stops correcting Android 14, decide whether the minimum goes
up to 15. The bulletins at <https://source.android.com/docs/security/bulletin> name the versions
that still get corrections. The minimum is `minSdk` in `app/android/app/build.gradle.kts`.
