# Decisions

Newest last. One entry per decision, with who made it.

## 2026-12-27: how to read the table of prevailing texts (specification 3.3)

Settled in the specification, from the instructions of the reference site.

- Every line in the table belongs to the **cast** hexagram, including the non-changing line
  with four or five changes. The transformed hexagram governs only where the table names it.
  Zhu Xi's classical method differs here and is not used.
- "The middle line" with three changing lines is the middle one of those three.
- 用九 and 用六 are our addition: the classic wrote them for exactly that case.

## 2026-12-27: application ID

`com.cristallumnis.iching`, confirmed by the owner. It does not contain the app's name and
cannot change after publication. The iOS bundle uses the same.

## 2026-12-27: how the Chinese text is built (proposed, for the owner to confirm)

The Gutenberg copy is the base, corrected by `docs/source-comparison.md`. It cannot be used
as it stands: 48 line 6 says 無吉 where the classic says 元吉, which reverses the omen. The
corrected text will be produced by a script from the two files and the table of corrections,
never typed by hand.

## 2026-12-27: the Wilhelm scans (proposed, for the owner to confirm)

They are a post-war reprint and not the 1924 printing (`sources/README.md`). We use them,
because nothing in them is by another author, and leave out the advertisements at the end of
volume 2.

## 2026-12-27: one workspace, one lock file

The repository is a Dart workspace, so one `pubspec.lock` covers the app and the packages and
one check covers all dependencies.

## 2026-12-27: who publishes

Cristallumnis, the company, publishes the app on both stores. Decided by the owner.

## 2026-12-27: a note where the Chinese sources differ

When the old copies of a line really differ, the app shows a short note on that line. The user
can turn these notes off in Settings. Decided by the owner. The content format needs the
optional note from Phase 2, and the setting joins the list in section 4 of the specification.

## 2026-12-27: how the engine keeps the oracle fair

- `VirtualCasting()` takes no argument, so nothing outside can reach the result. If the
  system has no secure source it fails: there is no weaker one to fall back on.
- One constructor accepts a known source. It is `@visibleForTesting`, so `flutter analyze`
  refuses it outside tests, and `secure_source_test.dart` refuses any other `Random` in the
  code that ships.
- With real coins, a coin nobody entered stays empty. It never counts as yin or yang by
  default, so a forgotten coin cannot become a line.

## 2026-12-27: old readings entered with real coins

Changes sections 3.1 and 5 of the specification, which gave every reading the date of today and
counted it as a consultation of the day.

- With real coins the user can say that the reading is an old one and choose its date, in a
  calendar field that starts on the current date. The record keeps the date chosen. Decided by
  the owner.
- An old reading does not count towards the number of the day, neither today nor on the date
  chosen. Recommended to the owner, who agreed.
- Details still to be shown to the owner in Phase 2 or 3: no future dates, and a record with no
  time and no number of the day, because the app does not know them and must not invent them.

The engine does not change. The field belongs to the real-coins screen (Phase 2) and the rule to
the journal, whose database must allow a record without a time or a number (Phase 3).

## 2026-12-27: visual direction A, "the scroll"

Chosen by the owner from two mock-ups. Almost empty xuan paper, wide brush strokes and bronze
coins: the gesture of the throw is the centre. Consequences in the code:

- The colours are `Ink.day` and `Ink.night` in `app/lib/theme.dart`. Cinnabar is only for
  changing lines and the seal. A test holds every text colour to WCAG AA on both papers.
- Paper, ink and coins are drawn by our own code (`app/lib/paint/`), once, into an image that
  the animation then moves. Their irregularities come from a fixed sequence of numbers
  (`Grain`), never from `Random`, so that the oracle stays the only user of chance.
- The Chinese is one tap away from each rendering. It shows at once only where there is no
  rendering yet.

## 2026-12-27: no Material, no plugin, our own bridge

The app is made of `package:flutter/widgets.dart` alone. Material would bring its own look and
its American and Brazilian texts, and it is leaving the framework for a package of its own.
Settings, the two sounds and the shake take about 150 lines of Kotlin and 100 of Swift, which
need no permission. Each would otherwise be a plugin to audit and keep up to date. The price is
that a text field, a switch and a calendar are ours to maintain.

## 2026-12-27: languages under review show only in test builds

No language is released, so a normal build has nothing to show and stops at the start: this is
invariant 5, kept by the code. The builds the owner tests are made with
`--dart-define=PREVIEW=true`, and About says that they are test versions with draft texts.

## 2026-12-27: the Chinese as it is shown

- `tools/content/build_classic.py` builds `content/classic.json` from the two copies and the
  corrections in `docs/source-comparison.md`. Nothing in it is typed by hand.
- One form for each character: 无 as in the specification, 于 as in the classic itself (於
  belongs to its commentaries) and 恆 as in table 3.4.
- Six places show a note on the sources: 26.3, 48.3, 49 judgement, 49.2, 51 image and 53.6.

## 2026-12-27: omens have one word per language

`content/omens.json` fixes the term for each formula of the classic (吉, 凶, 无咎 and so on), and
a test fails when a rendering leaves one out or adds one. The terms are proposals until the owner
approves the tone at Gate A.

## 2026-12-27: details of an old reading, as built

The calendar starts on today, shows no day after it as available and goes back to 1900. The
reading says its date and no time. Shown to the owner with the first Android version.

## 2026-12-27: Gate A, after the owner tried 0.2.0 on a phone

The owner approved the approach and asked for the next step, with rigour in the texts and
translations. Settled with it, in 0.2.1:

- **The figure in a reading opens the page of its hexagram**, and the reading waits below as it
  was. The figure alone would be a hidden door, closed to a screen reader, so words under the name
  do the same.
- **The coins are drawn in "How to ask" and in Learn**, with yin or yang and what each side counts,
  and Learn draws the four sums with their lines. A page names its drawing with `"figure"`.
  Wilhelm gives the same rule for the written side: volume 1, PDF page 304, "Schrift gilt als Yin
  und zählt 2, die andere Seite gilt als Yang".
- **Learn is to grow.** The owner wants the app to be as complete and serious as it can be, also in
  what it teaches about the book and the hexagrams. Everything there is traceable to `sources/`,
  like the texts.

The terms for the omens in `content/omens.json` stand with this approval. The texts stay drafts until
the owner approves them all at Gate B.

## 2026-12-27: after the owner tried 0.2.1

- **The shadow of a coin at night** is the brown of the day, 10 points lighter, with the same
  strength. The first one could not be seen, and a pale one, tried in 0.2.1, was too light. The
  owner asked for 10% over the first and will adjust it from there. The colours are `Ink.shadow` and
  `Ink.farShadow`.
- **The colour of the lines at night and the sound of the coins stay as they are.** The three other
  colours are kept in `docs/plan.md`.
- **Nothing moves but the coins.** The words below a cast keep room for the longest they can be, in
  any language and size of text (`RoomFor`), so that the coins and the hexagram stay still.
- **On an iPhone a finger from the edge goes back**, as the system's own pages do. It goes through
  the same door as the arrow, so it asks before a cast or a reading is lost.

## 2026-12-27: the journal, as built (Phase 3, first part)

- **`package:sqlite3`, not a bridge of our own to the SQLite of each phone.** A journal cannot be
  made again, so the code that the tests run on Linux must be the code of the phones, with one
  version of SQLite and not the one that each system happens to have. The price is four packages in
  the app and 17 more on the machine that builds it (`docs/dependencies.md`).
- **The texts of the time are kept once each.** A record points to the texts it was read in, and a
  text is stored again only when its words differ, whatever the version number says. The record
  offers "the text as it was then" only when it differs from the text of today.
- **The number of the day** is counted when Read is pressed, once, even with two quick taps. It is
  one more than the highest known for that date, in the counts or in the saved readings. An old
  reading neither has a number nor counts.
- **Known gap in that number.** Counts of more than two days ago are deleted, as section 5 asks. If
  the clock of the phone jumps forward by more than two days and then back, the numbers of readings
  *not* saved on that date can come again. Those of saved readings cannot.
- **What is deleted is overwritten** in the file (`secure_delete`), not only marked as free.
- **A journal from a newer app, or a file that is damaged, is left as it is.** The app says so and
  goes on giving readings. It never deletes or replaces a file that it cannot read.
- **The file stays out of the backups of the phone**: `noBackupFilesDir` on Android, and on iOS a
  folder marked to be left out, with complete file protection. The iOS side was written on Linux:
  CI compiles it, and nobody has seen it run yet.
- **Search runs in Dart.** SQLite ignores case only in ASCII, and "decisao" must find "decisão". By
  tag, a reading is found when it has any of the tags chosen.
- **A reading that changes nothing has no transformed hexagram** in a search.
- The specification changes nowhere, except that the question, the notes and the tags are edited on
  one page, the same that saves them.

## 2026-12-27: sharing, as built (Phase 3, second part)

- **The page before sharing shows exactly what goes**, as a picture or as text, and the question
  only when the user turns it on, each time. Topics and notes cannot go: the code that makes the
  picture and the text never receives them. The date does not go either, for nothing asks for it.
- **The picture is 1080 pixels wide on every phone**, on the paper that the user has, by day or by
  night. It has the figure, the text that prevails and the transformed hexagram. The text has the
  interpretation too, which would be too long for a picture.
- **On an iPhone no file is written**: the picture goes from memory. Android passes pictures as
  files, so one waits in the private cache, readable only by the app that the user chose. It is
  deleted five minutes after the user comes back, because some apps read it late, and whenever the
  app starts.
- **Saving the picture to the photos of an iPhone** is one of the choices of the system, and iOS
  asks for permission when the user takes it. Without the words for that question iOS would close
  the app. Android needs no permission.
- On Android the file is given by `FileProvider`, from `androidx.core`, which Flutter already
  brings. It adds no permission and no network.

## 2026-12-27: the app lock, as built (Phase 3, third part)

- **Off until the user turns it on**, and only the owner of the phone turns it on or off. The phone
  decides who the owner is, by finger, face or code. The app only hears yes or no.
- **It closes when the app starts and whenever it goes out of sight**, with no time of grace. This
  includes going to another app to share a reading. What was open stays as it was behind the closed
  page, also a consultation half made.
- **It is a door, not a cipher.** It keeps out somebody who holds the unlocked phone, which is the
  threat of section 9. The journal file is protected by the phone's own encryption, as before.
- **A phone that lost its code opens the app.** To remove the code one must know it, so whoever did
  it could open the app anyway, and the user would otherwise lose the journal.
- **While it is closed nothing behind it moves**: not with the back button, the keyboard, a shake of
  the phone or a screen reader.
- **The list of open apps shows no page.** Android 13 and later have a way to say only that. On
  Android 11 and 12 the only way is `FLAG_SECURE`, which also stops the user's own pictures of the
  screen while the lock is on. On iOS our paper covers the app as it leaves, and goes away only when
  the closed page is drawn.
- **`BiometricPrompt` asks on Android**: finger, face or code, in one page of the system. It takes
  the code from Android 11 on.
- **One new permission, `USE_BIOMETRIC`**, which Android gives without asking the user. iOS asks
  before the first use of Face ID, in the words of `InfoPlist.strings`.
- No plugin: `local_auth` would do the asking, and we would still have to write the rest.

## 2026-12-30: Android 11 and later

Decided by the owner, on one condition: that no function of the app is lost for it. The same day the
owner had first chosen Android 14, the oldest version that Google still corrects, and changed it on
seeing how many people each choice reaches.

- **Whom it reaches.** By Google's own count of 1 October 2026, 88.2% of the Android devices in use
  have Android 11 or later, and 56.3% have 14 or later
  ([table](https://composables.com/android-distribution-chart)).
- **What Google supports.** The
  [Android security bulletin of December 2026](https://source.android.com/docs/security/bulletin/2026/2026-12-01)
  has corrections for Android 14, 15, 16 and 17, and for none before. A phone with 11, 12 or 13 may
  have holes that nobody closes. The app cannot mend that. It asks for no network and keeps the
  journal in its own folder, there as everywhere.
- **Why 11 and not less.** From Android 11 on, one page of the system asks for the finger, the face
  or the code of the phone, which the lock of the app needs. Older versions need another way.
- Raising the minimum later leaves people who already have the app without new versions, though what
  they have goes on working.
- The emulators in CI are Android 11, the oldest, and Android 16, which the app is made for.

## 2026-12-30: the backup, as built (Phase 3, fourth part)

`docs/backup-format.md` describes the file.

- **The phone does the cipher**, as the specification asks: `javax.crypto` on Android, CryptoKit and
  CommonCrypto on iOS. A file made with other libraries is the judge on both systems.
- **A passphrase has at least 8 characters**, and the page advises four or five random words. The
  specification gives no number. It was 12 until the owner chose 8 on 2026-12-31: see below.
- **A wrong passphrase and a damaged file give the same message**, because the cipher cannot tell
  them apart. A file that is not ours, or from a newer app, is refused before asking for anything.
- **A restore only adds.** A reading that is already on the phone stays as it is, even when the file
  has other notes for it. It happens whole or not at all.
- **The counts of the days, the settings and the language stay out of the file.** A count matters for
  two days on one phone.
- **The date beside "Backup" is that of the last file that the phone said was written.** Whether a cloud
  has sent it is something the app cannot know, having no network.
- **The notice after the fifth reading** stands once on the page of the reading just saved, with a way
  to the backup, and never comes back. It does not show for who already has a backup.
- **"Delete everything"** deletes the journal, the counts and the shared pictures. Since 2026-12-31
  it leaves the settings and the lock: see below. It also deletes a journal that the app cannot open,
  which nothing else in the app does. Backups elsewhere are out of its reach, and it says so.
- **The page where the user chooses a file closes the app lock**, like any other way out of the app.

## 2026-12-30: how the texts of the 64 hexagrams are written (Phase 4)

- **The books are read for every hexagram, not remembered**: the Chinese, the Zhengyi, Legge and
  Wilhelm. Where they part, `docs/divergences.md` has what each says and why we chose.
- **The same Chinese is the same word in the whole book.** The omens are in `content/omens.json`,
  the names of the 64 and the other words that come back are in `docs/glossary.md`.
- **The names were chosen for all 64 before writing**, so that no two are alike and pairs answer
  each other: 9 and 26, 28 and 62, 41 and 42, 63 and 64.
- **Three terms join the omen table**: 无大咎, 咎 and 孚. Before, a rendering could leave out a
  question such as 何咎 and no test would see it.
- **An omen term counts only as a whole word**: "culpado" is not "culpa".
- **The Chinese is cut where the rendering is cut.** The punctuation of the Gutenberg copy is
  modern. Where it goes against the reading we follow, `CUTS` in `tools/content/build_classic.py`
  moves it, and the script checks that no character changes.
- **The line of yin is "broken" and "partida"** in every text. Before it was "open" and "aberta" in
  some and "broken" in others.
- **Learn has three parts and sixteen sections**: consulting, reading a hexagram, and the book. Each
  section opens on its own, so the page is also its index. Two new drawings: the eight trigrams,
  and hexagram 63 with the places numbered. Every section has a `basis`, as the hexagrams do, and a
  test keeps true what Learn says that we counted in the Chinese.
- **Learn says that the rule of the prevailing text is a help and not the book's**: Wilhelm reads
  every line that changes (volume 1, PDF page 303). The rule stands, as section 3.3 gives it.
- **Learn does not touch the modern readings by philologists.** Section 6.2 would allow them, with a
  label, but no book in `sources/` holds them.
- **A reading saved when its hexagram had only the Chinese** still shows that as "the text then",
  and says why. The page of the reading shows the texts of today.
- **11, line 4: 不戒以孚 is now "unwarned, in sincerity"** (it was "in good faith"), so that 孚 has
  one word. The owner had read the earlier wording at Gate A.
- **Every text was translated back by someone who had not seen the work** (specification 8, step 2):
  four checkers, half of a language each, wrote down what our words say before opening the
  Chinese, and then compared. 514 texts in each language. In Portuguese, 1 error and 14 doubts;
  in English, 2 errors and 22 doubts. All were looked up in the sources and settled: most were
  mended, in both languages where both had them, and the few that stay are in
  `docs/divergences.md`. The checkers were not people, so this does not replace a reader of
  classical Chinese.
- **257 English renderings were written again**, most of them because the same checkers heard the
  Baynes translation in them (specification 6.1). Part of the likeness was Wilhelm's German, which is in `sources/`,
  and part is forced by a short Chinese line. Where another honest wording existed, it was taken,
  from the Chinese, Legge or the Zhengyi. No copy of Baynes was opened to compare.
- **The mended renderings were translated back a second time** by two new checkers: 79 in Portuguese
  and 263 in English. No error; 6 doubts and 4 doubts. 25 and 27 renderings were mended after it,
  from the sources, and those last ones have not been translated back again. The whole check of
  section 8, step 2 is to be run once more on the texts that the owner approves.
- **Two voices in the book speak to someone as "tu"** in Portuguese: 27 line 1 (爾) and 61 line 2
  (吾與爾). Legge puts the first between quotation marks. The app still speaks to the reader in the
  third person.
- **Two English omen terms changed after Gate A**, for the same reason: 利有攸往 (now as in the entry
  of 2026-12-31 below) and 无不利, "there is nothing unfavourable" (it was "nothing that is not
  favourable"). The meaning and the Portuguese stay. **For the owner to confirm at Gate B.**
- **勿用 is an omen only when it stands alone.** In 3 judgement, 33 line 1 and 62 line 4 it opens a
  sentence ("do not set out"), and the exceptions in `content/omens.json` say so.

## 2026-12-31: after the owner tried 0.4.0

The fingerprint opened the lock, and a backup took less than a second and came back whole, on the
owner's own phone. What changed is the owner's choice, except where it says otherwise.

- **A passphrase of 8 characters is enough.** The owner does not want to bother who does not care,
  and who cares can write a longer one. The cost was said and accepted: the file may end up in a
  cloud and be attacked without limit of tries, and 8 characters that a person chose do not last
  there. The advice of four or five random words stays on the page.
- **Backup and "Delete everything" are at the end of the journal**, no longer in Settings. "Delete
  everything" deletes the whole journal, with its questions, topics and notes, and leaves every
  setting as it is, the lock and the date of the last backup too. This departs from sections 4 and 9
  of the specification, which were changed with it.
- **They are not there while a search is on** (our choice). Below what a search found, "Delete
  everything" could be taken to mean only that.
- **The page of a reading says "Reading" and that of a hexagram says "Hexagram"**, in the top line,
  which stays while the rest scrolls. The hexagram is the first thing on both, at the same place, so
  nothing jumps from one to the other: a test compares them. For that, the question, the date and
  the topics moved below the hexagram, just before the answer.
- **The part of a hexagram that was called "Reading" is now "Interpretation"** (our choice), or the
  page of a hexagram would hold the name of the other page.
- **The coins of the first page begin too.** A screen reader still has only the words for it.
- **The publisher is shown as "Cristallumnis, Lda., Torres Vedras, Portugal".**

## 2026-12-31: after the owner tried 0.5.1

- **The repository is public**, and the owner chose to leave it so. They were told first that anyone
  can read and copy the code, the texts and the books in `sources/`, and that the page of the
  Bochum scans of Wilhelm says "Copyright © OAW 2024" and gives no terms. Section 6.1 of the
  specification asked for a private one, and was changed. Since 2027-01-01 `LICENSE` says what
  others may do. No key, password or address was found in the history.
  Making it private again, or deleting a file, does not call back what was already copied.
- **"Reading" and "Hexagram" are in the middle of the top line, and 2 points larger.** Beside the
  arrow they seemed to say where the arrow goes.
- **After the sixth throw the coins open the reading too.** A screen reader still has only the words
  for it, so that it does not find the same thing twice.
- **Among several changing lines, the one that prevails says so.** With four or more, none of them
  prevails (section 3.3): there the section says which text does, and that it is at the start of
  the reading (our choice, or its absence would look like a fault).
- **The name of a hexagram is never broken.** The owner saw "Contentamen/to" and asked for a hyphen.
  A hyphen would need the rules of each language, so the letters get a little smaller instead.
  This was already meant to happen: the measure forgot that Android enlarges small letters more
  than large ones, and that the user may have asked for bold text.
- **Turning the vibration off turns off all of it**, also that of the switches and the topics.

## 2026-12-31: Portuguese and English say the same, sentence by sentence

- **Asked for by the owner**, after correcting a sentence of hexagram 1: the Portuguese read as an
  interpretation of the English, when people must be able to trust it as a translation. He wants it as
  close as possible to the original.
- **"The original" is read as the Chinese.** It decides over both languages, and the Portuguese
  and the English then say the same. The rule until now, each written from the sources and not one
  from the other, is what let them part. Section 8 of the specification has the new rule.
- **All 64 were gone through again**, with the Chinese, the English and the Portuguese side by side.
  Hexagrams 1 to 14 and 60, the first written, had moved furthest apart. Where the English was the
  one further from the Chinese, the English changed.
- **Two English omen terms follow the Chinese more closely**: 利有攸往 is "it is favourable to have a
  destination" (it was "to go towards a goal", which adds a movement and a purpose), and 勿用 is "do
  not act" (it was "not the time to act", which adds a time). The Portuguese already said "ter para
  onde ir" and "não agir". The second was read by the owner at Gate A. **Both for the owner to confirm at
  Gate B.**
- **What this costs**: some Portuguese sentences are plainer than they were. A test cannot see
  whether two sentences say the same, so this rule is kept by reading.
- **One checker, who had not seen the work**, then read the 514 renderings of each language against
  the Chinese and against each other, and the 317 interpretations that had changed: 2 errors and 24
  doubts. One doubt stands, 35 line 6, with its reason in `docs/divergences.md`; the rest were mended.
  The owner asked for one agent at most. This does not replace the back-translation of section 8,
  step 2, which is to run once more on the texts that he approves.

## 2026-12-31: accessibility and speed for version 1 (Phase 5, first part)

- **Every page tells a screen reader that it opened, and its name.** Flutter does this only for the
  pages of Material, which we do not use, so a blind person was not told that the page had changed.
  TalkBack says the title. VoiceOver goes to the first thing on the page, as in the apps of Apple.
- **The "Reduce Motion" of an iPhone counts as the "Remove animations" of Android.** Flutter keeps
  the two apart, and only the second one stopped our animations.
- **The lines of a hexagram are heard from the bottom up**, as they are read; a coin that the user
  turns by hand is said again; and the Chinese is said by a Chinese voice, if the phone has one.
- **A test version measures itself**: About says how long the app took to open and how many frames
  of the last cast were late. The specification asks for figures from a phone of the middle range,
  and the emulators of CI have no real graphics. The figures never leave the phone.
- **CI measures the opening** on its two emulators and fails at 2 seconds or more.
- **The integration test runs on an iPhone simulator too**, with our Swift and the SQLite of the app.
- **What Apple is told about the disk calls of SQLite**: reason `E174.1`. None of Apple's reasons
  says exactly what SQLite does, which is to ask on what kind of disk the file is before it writes.
  SQLCipher, which is SQLite with a cipher and ships in many apps,
  [declares the same](https://github.com/sqlcipher/sqlcipher/blob/master/sqlcipher-resources/PrivacyInfo.xcprivacy).
  The answer of an Apple engineer (<https://developer.apple.com/forums/thread/861564>) stays unread:
  the forum does not open for programs. If Apple objects at the first upload, build SQLite for iOS
  without those calls (`SQLITE_ENABLE_LOCKING_STYLE=0`).

## 2026-12-31: how a version reaches the stores (Phase 5, first part)

- **The owner starts it by hand**, on the main branch: `.github/workflows/release.yml`, and
  `docs/publicar.md` says how. It refuses to work while no language is released.
- **The Android file is downloaded and sent to Google by the owner.** Sending it from CI would need
  one more key with power over the account, to save one step.
- **The iOS file goes from CI to App Store Connect**, because it can only be sent from a Mac. Apple
  keeps the certificate (cloud signing), so the only key is that of App Store Connect.
- **The keys are secrets of the environment `stores`**, which only the main branch can read. The
  repository is public, and a pull request never sees them.

## 2026-12-31: how vulnerabilities are looked for and reported

Asked for by the owner, on the model of another repository of theirs. The choices are ours, except
where it says otherwise.

- **CodeQL does not run in pull requests** (the owner's choice). It runs in `main` when our Kotlin,
  our Swift or a workflow changes, once a week, and by hand.
- **CodeQL cannot read Dart**, which is most of the app, and GitHub has nothing of its own that does.
  There the guard is `flutter analyze`, the tests, and `tools/check_no_network.py`.
- **Dependabot watches the Dart packages and the actions, not Gradle.** Gradle and its plugins have
  the versions that our Flutter was made for. A pull request with later ones would ask for something
  that Flutter does not fully support yet.
- **The version of Flutter is pinned in the `pubspec.yaml` of the root**, no longer in that of the
  app. Dependabot reads only the first to choose its Flutter. Without the pin there it would take the
  newest, which the app refuses, and would stop at the next version of Flutter.

## 2026-12-31: the material for the stores (Phase 5, second part)

- **One file per field in `store/`, one folder per language**, so that the owner copies and pastes.
  `store_test.dart` holds the limits of the stores, the words that section 11 forbids and the
  lexicon of each language. It also wants the first line, the subtitle and the first caption to say
  that this is a book of wisdom.
- **The app draws its own pictures**, so they can be made again in a minute when a text changes, and
  they never show a page that the app does not have. The frame is a line of ink and no maker's phone.
  The app is drawn 680 points wide on a tablet, narrower than a real one, to be read in a small
  picture. They are not in the repository: 50 MB that a command makes.
- **The first picture is a reading and not the coins**, because section 11 wants the book to be
  evident there: hexagram 61, line 2, the crane that calls from the shade.
- **The public privacy policy is the text in the app**, read from the same file, and a test compares
  them. The page adds only who answers and what is done with a message. The owner chose GitHub Pages
  over the site of the company; `pages.yml` sends them with each version for the stores.
- **Age 13 and over** on both stores (confirmed by the owner): the old texts name wine,
  weapons and punishments, and Apple's own definitions put a mention of alcohol at 13+.
- **Encryption**: only what is in iOS, for which Apple asks for no document (page read on
  2026-12-31). `ITSAppUsesNonExemptEncryption` is not in Info.plist: it is a declaration by the
  company, and the owner answers it in App Store Connect the first time.
- **The notes for Apple say nothing that we cannot show**, and `docs/app-review-notes.md` lists what
  must not be claimed: that a sinologist checked the texts, or that people alone wrote them.
- **Nothing of a test version reaches a store** (asked for by the owner): the measures, the notice
  that the texts are drafts and the languages under review. All of it is in `app/lib/preview.dart`
  or asks `isPreview`, and the compiler leaves it out of the other builds.
  `tools/check_store_version.py` looks for the notice in what was compiled, and `release.yml` stops
  before it sends anything. CI looks in a test version too, where the notice must be found, so that
  the check cannot pass by looking in the wrong place. What stays is one answer of `MainActivity.kt`,
  the time when the app started, for which nothing asks. The words are only in Portuguese, so that
  no language has to translate what its readers never see.
- **The cast is smooth on the phone of the owner**, a Samsung Galaxy S25 Ultra with version 0.6.0:
  of 1476 frames, 3 took more than 17 ms, and the slowest 25 ms. It is a fast phone, and the
  specification asks for one of the middle range, which is still to be measured. At 120 frames a
  second a frame has 8 ms, and this count does not see those that miss it.

## 2027-01-01: the user chooses whose text to read (specification 6.5)

Asked for by the owner, who chose on a decision card to begin with Legge and to leave Wilhelm for a
later version. The rest is ours, for the owner to see in the pull request.

- **Ours is the default.** The choice is in Settings, *Text of the hexagrams*, and holds for every
  page with a hexagram. In the code it is an `Edition`; a null one is ours.
- **Legge's text stands alone, without our interpretation.** It explains our rendering, and the two
  part in the places of `docs/divergences.md`. So who chooses Legge has no essence, and the harsh lines
  come without the care of specification 6.4. The questions and the trigrams stay, and a note says
  that they are ours.
- **The names of the hexagrams stay ours**, with Legge's beside them: one name for each hexagram in
  the lists, in the journal and in what is shared, whatever the user reads.
- **Word for word as printed in 1882**, with his brackets, his accents and the italics of his spelling,
  which change the sound: *K*un is not Kun. In the file an italic is between two `_`. The letter that
  looks like a 3 is Ʒ. Our renderings are in italics, and his too, so there his italics stand upright.
- **How the text was read.** Two automatic readings of the scan were compared line by line: the one that
  came with the PDF and a new one, by Tesseract. Where they disagreed, and in every heading and every
  Chinese name, the page itself was looked at. Then six pages drawn by lot were read whole against the
  image, with no mistake found. The others were not read whole, so a mistake that both readings make in
  the same way could have escaped.
- **Three tests hold it** (`tools/legge`). Every word that differs from the epub is listed in
  `differences.json`. Each of the 384 lines says its own place and whether it is divided, as in the table
  of specification 3.4. Each image names its two trigrams.
- **The slips of the printer stay**: a bracket that never closes in 4 line 2, one that never opens in the
  image of 13 and in 62 line 6, and the name of 20 without its accent in the image. For 38 the heading
  has the *Kh* in italics and the text has not: the app follows the text.
- **A saved reading keeps the edition** under a name of its own, `legge/60`, beside the texts that it
  always had. The format of the backup does not change.
- **An edition has a status**, as a language has, and users see it only when it is `released`. Learn
  speaks of it, so a test wants it released together with the first language.
- **Legge's notes stay out**: see `docs/plan.md`.

## 2027-01-01: The changing lines and the close of the reading (specification 4)

The owner asked for three changes after trying the test version with Legge.

- **A line that does not prevail is folded** behind its title and a plus, in whatever text the user
  reads: it can turn the reading around, and the answer is the line that prevails. With four or five
  changes every changing line is folded, as the one that prevails does not change; with six alike the
  text of all six lines is open and the six are folded.
- **The line that prevails is titled like the others**, soft, in both papers. Its title still says that
  it prevails. Only the answer at the top keeps the strong ink.
- **A second rule, brushed from right to left**, stands between the trigrams and the three questions:
  the same stroke as the rule above the sections, mirrored. Only the reading has it, saved or not; the
  page of a hexagram is as it was.

## 2027-01-01: the front page on GitHub

Asked for by the owner: the page of the stores, in English, as `README.md`.

- **It repeats the description of `store/en-GB/` word for word**, and `store_test.dart` compares them,
  so a change in one cannot leave the other behind. It adds that the app is not in the stores yet.
- **Its pictures are in the repository**, in `docs/front-page/`, because GitHub shows them from there:
  the six of the iPhone at half the size, and the top of the page for the light and the dark theme
  of GitHub. Each drawing adds 3.5 MB to the history, so draw them again only when what they show
  has changed: `cd app && flutter test tool/draw_store_test.dart --name GitHub`.

## 2027-01-01: the licence

The owner asked for a licence that protects the work, and may sell the app for about one euro.

- **All rights reserved, with the code in sight** (`LICENSE`). Others may read, build the app to check
  what it does, and quote. An open licence, or one of the Creative Commons, would let others publish
  the texts or a copy of the app, and it cannot be taken back from those who already have it. This
  one can be opened later.
- **Building it to check it stays allowed**, because `SECURITY.md` asks people to look for
  vulnerabilities, and nobody can trust a promise of privacy that they may not test.
- **It claims nothing in what is not ours**: the Chinese text, Legge, Wilhelm, the scans in
  `sources/`, the fonts and the packages.
- **The price is decided before the first version on Google Play.** An app that was free there cannot
  become a paid one ([Google](https://support.google.com/googleplay/android-developer/answer/6334373),
  read on 2027-01-01). A paid download needs no code and no network, so invariant 1 holds.

## 2027-01-01: the icon is hexagram 61

The owner asked for the figure at the top of `README.md` as the icon, in place of the trigram Fire,
if its changing line says something good.

- **It does.** Line 2 of hexagram 61, 中孚, is the crane that calls from the shade and is answered by
  its young. The line has no omen word of its own; the judgement says 吉, good fortune. The Great
  Treatise reads it as good words that are answered from a thousand miles away
  (`sources/zhouyi.txt`, 繫辭上). When the line changes, the hexagram becomes 42, 益, Increase.
- **The seal 易, "change", stays inside the app.** It is easier to see when small, but any edition of
  the book could use it.
- `app/tool/figure.dart` paints the figure for the icons, the top of the page in the stores and that
  of `README.md`.

## 2027-01-01: the stores and the front page name the three texts

- **Ours comes first, then the choice.** The descriptions say that the first text is ours, and that
  Legge's English and Wilhelm's German can be read in its place. They say the language of each, so
  that nobody installs the app to read Wilhelm in English or in Portuguese.
- **German is not a language of the app**, so the top of `README.md` no longer lists it as one.
- **"wilhelm" is not among the keywords for Apple.** In English and in Portuguese, who searches for it
  most likely wants a translation that we do not have: that of Baynes, or one into Portuguese.
  "legge" is among the English ones, in place of "china", which "chinese" already covers.
- **Apple is told that there is content of others.** Before, the answer was no. The two translations
  are in the public domain, and the rule asks only to be allowed to use them
  ([App information](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information),
  read on 2027-01-01).
- **A translation that is turned off leaves the stores too.** `store_test.dart` compares the
  descriptions, `README.md` and the notes for Apple with `"on"` in `content/editions.json`.
- **The pictures stay.** They were drawn again with the German in, and only the fall of the coins in
  picture 2 was different.

## 2027-01-01: Wilhelm's German is a third choice (specification 6.5)

The owner wants Chinese, German and English in version 1, with our own text. So *Text of the
hexagrams* has a third option, *Richard Wilhelm, 1924*, in his German in every language of the app.
It replaces "Wilhelm later" for the German; a translation of Wilhelm into other languages is still
for later. The English of Cary F. Baynes is not used: it is protected, and the owner was told so.

- **The same rules as Legge**: no interpretation of ours beside it, the names, questions and
  trigrams ours, and a note that says so. A screen reader says the text in German.
- **Only Book 1, the text**: judgement, image and the six lines of each hexagram, with the seventh
  for 1 and 2, without Wilhelm's commentary. The names are those of his headings, in the letters of
  his table of contents: *Des Großen Übergewicht*, not *DES GROSSEN ÜBERGEWICHT*.
- **Each verse keeps its line**, as Wilhelm set it. Two verses that the printer broke at the end of
  the page width are joined again (52 and 54, in the image). A word cut there with a hyphen is whole.
- **Each line begins with his label**, "Anfangs eine Neun bedeutet:", which says the place and the
  kind of the line as Legge's words do. The small circle or square before some labels is left out:
  they mark the rulers of the hexagram (volume 1, PDF page 301), and the app does not explain them.
- **The slips of the printer stay**: "mußt" for "muß" in the image of 28, and the letters set out of
  line in the image of 16 ("hervorgetönt", "Gotte"), which read as printed. Specks of dirt are not
  marks: a dot or a tick beside a word was looked at on the page.
- **How the text was read.** As for Legge, two readings were compared word by word: Tesseract and
  the one that came with the PDF. Where only one of the two was a word of a German dictionary of the
  old spelling, that one was taken. Every other disagreement, in 155 lines, was looked at on the page,
  and so were the 64 headings and every label that a reading gave another ending. Then the whole text
  of eight hexagrams drawn by lot (2, 12, 17, 24, 26, 38, 39, 45) was read against the image, with no
  mistake found. The others were not read whole, so a mistake that both readings make in the same way
  could have escaped.
- **Three tests hold it** (`tools/wilhelm`). Every word that differs from the hidden text of the PDF
  is listed in `differences.json`, and `places.json` says where each printed line stands. Each of
  the 384 labels names the place and the kind of its line, as in the table of specification 3.4.
  Each image names its two trigrams. The check reads the PDF with `pdftotext`, which CI installs.
- **A later printing.** The scan is the post-war reprint of Düsseldorf and Köln (`sources/README.md`),
  not the Jena printing of 1924. No later material was found in it, and the owner can compare a few
  pages with the Jena copy to close the doubt.
- **Status `draft`**, like Legge: users see it only with the first released language.

## 2027-01-01: one page compares the translations (specification 6.5)

The owner wants users to know what they choose. *Compare the translations* opens the page from
Settings, under the choice, and from the end of Learn.

- **Line 2 of hexagram 2 stands for all.** It is short, and it shows what each translator does:
  不習 is "without repeated efforts" in Legge, with what he adds in brackets; Wilhelm writes "Ohne
  Absicht", without intention, which the character does not say. A test keeps the words of the page
  equal to those of the two editions.
- **The second example goes the other way**, so that the page is fair. Of 元亨利貞 Legge makes four
  qualities, and says himself that the other reading, of an oracle, is possible (PDF page 93).
  Wilhelm and ours have the oracle.
- **What is said of each comes from his own preface or notes.** Legge: brackets and no literal
  version (PDF pages 19 and 20), sixty-four short essays (38), divination is vain (71). Wilhelm: his
  Chinese teacher (volume 1, PDF pages 9 and 10), a text as brief as possible (20), a book for those
  who are not scholars (21), verse (23).
- **It says of ours what is weak**: it is new, and no specialist in classical Chinese has reviewed
  it. This is true today. If the owner has it reviewed, the sentence changes.
- **Left out:** that both translators were taught by scholars of the school of Zhu Xi. It is said in
  a review that we read, but not in `sources/`.
- **Baynes is named, not quoted.** What the page says comes from the notes of that edition, which
  the owner sent, and not from its text of the hexagrams.
- **Where no edition is released the two links are hidden**, and the page with them.

## 2027-01-02: a translation is chosen whole, and each one is a module (specification 6.5)

Asked for by the owner after trying 0.9.0. It replaces two decisions of the day before: that the
names and the trigrams stay ours, and that the page says whose text it is.

- **The names are the author's**, in the title, the list, the journal, the reading and what is shared.
  Legge does not translate them: in his text hexagram 1 is *Kh*ien. They are the names at the head of
  each hexagram, and the 64 headings of Legge were looked at again on the pages. So 38 now has the
  *Kh* in italics, as its heading has, while the text below it has not.
- **The trigrams are the author's too**, each from the one table where he gives them all together:
  Legge, page 32, "Fû-hsî's trigrams"; Wilhelm, volume 1, page V of the introduction. The table has
  the name, what the trigram stands for and its quality. The names begin with a capital, as at the head
  of the hexagrams made of the same trigram twice. What we say of a trigram above or below is our
  interpretation, and goes as the rest of it does.
- **What stays in the language of the app** is what is not the translation: the interface, the three
  questions, the notes on the sources, and Learn, which teaches the trigrams in our words. "Judgement"
  and "Image" are part of the interface. Wilhelm has titles for them, "Das Urteil" and "Das Bild", but
  Legge has none, and they help who reads in a second language to find the way.
- **No note on the page.** Who chose a translation knows it. The name of the author is still in what is
  shared, which others read, and in a saved reading whose text is not the one in use now.
- **The rule above the questions is the one above the sections**, no longer mirrored, and the page of a
  hexagram has it too.
- **A module has one switch**, `"on"`, in `content/editions.json` or `content/languages.json`. A
  section of a page that speaks of reading a translation names it in `"editions"`, and is hidden with
  it. So Learn no longer names the two in "Our sources" as texts to choose: the page that compares them
  does. `app/test/modules_test.dart` runs the app without each translation, without both and without
  each language.
- **A switch does not take the file out of the app.** If a licence ends, the folder goes too, with its
  lines in `content/pubspec.yaml` and `content/editions.json`. A saved reading in those words then shows
  ours, which it also keeps.

## 2027-01-02: the lines of a reading, the size of the text, the spelling of names (specification 4 and 6.5)

Asked for by the owner after trying 0.10.0.

- **A reading shows all six lines**, from 1 to 6, under "Lines of the hexagram". The one that prevails
  is open. With four or five changes it is a line that does not change, and the old list, of the
  changing lines only, had to send the reader back to the start of the page. Each title says what the
  line does: "changes", "changes and prevails" or "prevails", all three in red, as the owner asked, and
  the other lines have only their number, in a softer ink.
- **The other lines can be read, but are not the answer.** Wilhelm says that a line at rest does not
  count for the reading (volume 1, page 281), and six equal texts would invite the reader to pick the
  one that pleases. Hence the difference in the titles, and a sentence in Learn.
- **Learn has a chapter on the order of a reading**: the cast hexagram is the situation now, the lines
  that change are the movement and the advice, and the transformed hexagram is where it tends if the
  advice is followed. This is what Wilhelm says on the same page: the first hexagram is the starting
  point, from which the line and the advice beside it lead to the final situation. We say "tends",
  not "will be" (section 2).
- **The lines are closer**, as an open one no longer leaves an empty line of text below it. A closed one
  still takes 48 points of height, the smallest size that is easy to touch (section 7).
- **An empty line of text stands between the last rule and the three questions**, in the reading and on
  the page of a hexagram.
- **Large text adds two points to every size**, on top of the size set in the phone. It is added and not
  multiplied, as the small texts are the hard ones to read: 16.5 grows by an eighth and 28 by a
  fourteenth. The picture that is shared has a fixed size and does not change. The sum stops at 200%,
  up to which the tests know that every page fits a small phone: past that only the phone enlarges.
- **No pinyin beside a translation.** Legge does not translate the names: his name is the Chinese one,
  so the number goes with it, "36, Ming Î", and there is nothing below. Wilhelm translates them, and
  below is the Chinese name as he spells it, "3, Dschun", from his table of contents. A test compares
  the 64 with the hidden text of the scan; the 27 that it reads wrongly were looked at on the page. The
  same goes for the trigrams and for the text that is shared.
- **The names of Legge are those of 1882.** The Citadel paperback (copyright 1964) prints another name
  beside each figure, such as "K'uei" for his *Kh*wei. It is not in the edition of 1882: the
  publisher added it, in another system of spelling. The paperback also changes words of the text, as
  "the first nine" for "the first line" in 38. So it is not a source.
- **One rule divides a reading from what can be done with it**, with an empty line of text on each
  side, both right after the coins and in the journal.
- **In Learn, the order of a reading and which lines count most come right after "How it works"**, as
  the owner asked. The three steps begin with a word in green and bold, which the file marks with `*`.
  As old yin is explained only further on, the rule now says that it is the sum 6.

## 2027-01-02: which translations get translated, and which languages come first (specification 6.5 and 8)

The owner asked where we stand, and agreed with this.

- **Our text is the voice of the app in every language**, always written from the Chinese with the two
  masters beside it. Legge and Wilhelm are documents: who chooses one wants his words, and a
  translation of them is a translation of a translation.
- **Wilhelm is the exception, in Portuguese and English only, after version 1.** Many look for him and
  few read German. It is some 10,000 words for each. Both old translations in every language would add
  some 27,000 words to the 62,000 of ours, nearly half as much again to translate and to check.
- **Version 1 goes out in Portuguese and English**, as the specification says, before any other
  language. A correction that the first readers bring is then made in two languages and not in sixteen.
