# Security policy

## Reporting a vulnerability

**Please do not open a public issue for a vulnerability.** Report it in private: [Report a vulnerability](https://github.com/njardim/I-Ching-for-Life/security/advisories/new). Only you and we can read it until there is a fix.

Tell us:

- the version of the app, which is under *About and privacy*, the version of Android or iOS, and the phone;
- what happens, and the steps that lead to it.

Do not send us your own journal, a backup of it or its passphrase. A reading that you made up shows the problem just as well.

## What we want to know

- The app opens a connection, or something the user wrote leaves the phone other than by *Share* or by a backup that the user makes.
- Somebody can read or change a [backup file](docs/backup-format.md) without its passphrase.
- A backup file or another app can damage the journal, read it, or make the app run something.
- Somebody can get past the app lock, or see a page of the app in the list of open apps while the lock is on.
- Something other than chance decides a throw of the virtual coins, or somebody can know it before it falls.
- A problem in how we build, sign and publish the app, or in a [package that it uses](docs/dependencies.md).

## What is not a vulnerability here

- What somebody can do with the unlocked phone while the app lock is off. It is off until the user turns it on.
- What somebody can do who knows the code of the phone: the same code opens the app lock.
- A phone with root or jailbreak, or with a system that somebody has tampered with.
- A backup opened by guessing a weak passphrase, or one that nobody can open because the passphrase was lost.
- What the app or the cloud that the user chose does with what it was given.
- A flaw in Android, iOS or Flutter that affects every app. Report it to [Google](https://bughunters.google.com/), [Apple](https://security.apple.com/) or [Flutter](https://docs.flutter.dev/security), and tell us too if there is something that we can do about it.

## Supported versions

The app is not in the stores yet, so only the newest code in `main` gets fixes. Once it is, only the latest version in each store will.
