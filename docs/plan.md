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

## More editions of the hexagrams

The owner decided on 2027-01-01 that version 1 has our texts and Legge's (`docs/decisions.md`). What
comes later, in the order of the specification, section 6.5:

- **Wilhelm**, translated by us from the German of 1924. He died in 1930, so his German is free where
  protection lasts 70 years after death. Baynes's English is not, and must not be opened. The owner was
  advised to have a copyright lawyer look at it first. It needs `content/wilhelm/en-GB.json`, an entry in
  `content/editions.json`, the words of `editions.json` in each language, and a folder in
  `content/pubspec.yaml`. No code.
- **Legge in Portuguese and in other languages**, literal. The same file with the code of the language,
  and that code in `content/editions.json`.
- **The notes of Legge** on each hexagram, some 35,000 words. They explain his text, which today has
  no explanation in the app. They must be read against the pages first, as the text was.

## Which versions of Android

Decided by the owner on 2026-12-30: Android 11 and later, as long as no function of the app is lost
for it (`docs/decisions.md`). Look again before the first publication, and whenever something new
needs a later version: ask the owner then, with the share of devices of that day. The minimum is
`minSdk` in `app/android/app/build.gradle.kts`.
