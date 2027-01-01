# Notes for the review of Apple

Guideline 4.3(b) (read on 31 December 2026) names fortune telling among the kinds of app that the
store has enough of, and takes a new one only with "a meaningfully different or improved
experience". This is our case. The first part is pasted into *App Review Information › Notes*; the
second is the evidence, for us and for an appeal.

## To paste

A test keeps it under the 4,000 bytes that Apple allows.

```text
I Ching for Life is an edition of the I Ching, the Chinese book of wisdom some three thousand years old. The reader brings a question, throws three coins six times, and receives one of the book's 64 texts to read and think about. The app presents itself as a guide for reflection and says on its second page: "It does not say what is going to happen."

We know guideline 4.3(b) and built the app to be a different experience from what the store already has:

1. New translations that anyone can check. All 64 hexagrams were translated from the Chinese for this app, into English and into European Portuguese. Every text has its Chinese original one tap away. What the Chinese says is always kept apart from our interpretation of it. Short notes show where the old Chinese copies differ. In Settings the reader can choose, in place of our text, one of two classic translations in the public domain, each under the name of its author and word for word: James Legge, 1882, in English, or Richard Wilhelm, 1924, in German.

2. A fair and visible chance. The secure random source of iOS decides each coin at the moment of the throw. The question, the date and earlier readings play no part, and the app explains this in Learn. The reader can also throw three real coins and enter them.

3. Private by construction. The app has no network code, no account, no ads, no analytics and no purchases. It works in Airplane Mode from the first launch. Readings stay in a journal on the device, unless the reader shares one or saves an encrypted backup.

4. Nothing that pulls the reader back: no notifications, streaks, points or rewards.

5. A book to learn from. Learn has 16 chapters: how a hexagram is read, the eight trigrams, the history of the book and the sources we used. It says honestly that the book began as an oracle and became a book of wisdom.

6. A calm, original design, drawn by the app itself with brush, ink and paper, that works with VoiceOver, Reduce Motion and text at 200%.

HOW TO TRY IT (two minutes, no sign-in)
- Skip the three first pages. Write a question or leave it empty, and tap Begin.
- Tap the coins six times, then tap Read.
- Tap "Show the Chinese original". Open the sections below it.
- Tap Save, choose a topic, and find the reading in Contents > Journal. The encrypted backup is at the end of the journal.
- See Contents > Learn, and Contents > The 64 hexagrams.
- Contents > Settings > Text of the hexagrams changes whose translation you read.
- Contents > Settings > Lock the app uses Face ID, Touch ID or the passcode. It is off by default.

The backup file is encrypted only with what is in iOS (CryptoKit and CommonCrypto).
```

## The evidence

| Claim | Where it is proved |
|---|---|
| The text that a new user sees is ours | `docs/divergences.md` has each hard choice between the Chinese, Legge and Wilhelm; every text names its sources in `content/*/hexagrams`, and `checkHexagram` in `packages/iching_content` refuses one without them |
| Nothing is taken from the translation of Baynes | `content/lexicon/en-GB.json` has its formulas, and `content_test.dart` fails if one appears |
| Legge and Wilhelm are as they were printed, and may be used (guideline 5.2) | `tools/legge` and `tools/wilhelm` compare every word with the scans, on every pull request; `docs/decisions.md` says how the pages were read, and which ones whole. Legge died in 1897 and Wilhelm in 1930: `sources/README.md` |
| The Chinese is right | `docs/source-comparison.md`, made from two copies in `sources/` by a script; `tools/content` builds `content/classic.json` from them |
| The omens mean the same in both languages | `content/omens.json`, compared with every rendering in `content_test.dart` |
| Chance is fair | `packages/iching_core/test`: the exact chances of all 262,144 falls of 18 coins, 200,000 simulated readings, and `secure_source_test.dart`, which finds no other source of chance in the code that ships |
| No network | `tools/check_no_network.py` for the code and the packages, `tools/check_android_release.py` for the permissions of the finished APK. Both run on every pull request |
| No data collected | `app/ios/Runner/PrivacyInfo.xcprivacy`; `docs/dependencies.md` lists every package that ships |
| It can be used without sight, and with large text | `app/test/pages_test.dart`: every page at 200% on a small phone, names and targets of every control. On a phone with VoiceOver: **not tried yet** |
| Pictures, sounds and fonts are ours or free to use (guideline 5.2) | `docs/assets.md` |

## What we must not claim

- That a sinologist, or any reader of classical Chinese, has checked the texts. Nobody has.
- That people alone wrote them. The texts were written with an AI model and reviewed by the owner.
  If a reviewer or a reader asks, say so.
- That Wilhelm can be read here in English. We have only his German. The English that readers know is
  by Cary F. Baynes, is protected, and is not in the app.
- That this is the only app without network or the only one in European Portuguese. We have not
  looked at all of them.
- That the code can be read by anyone, unless the repository is still public on that day.

## If it is refused

Reply in App Store Connect with the point of the evidence that answers the reviewer, and offer a
call. A second refusal under 4.3(b) can go to the App Review Board. Do not send the same build
again with another name: guideline 4.3(a) treats that as spam.
