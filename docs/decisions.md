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
