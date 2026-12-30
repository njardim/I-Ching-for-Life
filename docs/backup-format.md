# The backup file

One file, `i-ching-2026-12-27.iching`, that the user keeps wherever they want. Android and iOS write
and read the same bytes. Anybody with the passphrase can open it without the app, by what is written
here: `tools/backup/make_example.py` does it with other libraries.

## The file

| Bytes | What |
|---|---|
| 7 | `IChingB`, in ASCII |
| 1 | The version of the format: 1 |
| 4 | How many times the passphrase is stirred, as an unsigned number, the largest byte first |
| 16 | The salt |
| 12 | The nonce |
| the rest | The content, encrypted, and the 16 bytes of the tag |

The first 40 bytes are the header, which anybody can read. The salt and the nonce are new in every
file and come from the secure source of the phone.

- **Key.** PBKDF2 with HMAC-SHA256 (RFC 8018), 32 bytes, from the passphrase and the salt. The app
  writes 600,000 rounds, which is what the
  [OWASP Password Storage Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html)
  asked for on 2026-12-27, and reads up to 10,000,000.
- **Passphrase.** Without the spaces at both ends, in Unicode NFC, in UTF-8. Without NFC, "ã" written
  as one letter on one phone and as "a" and "~" on another would give two keys.
- **Cipher.** AES-256-GCM with a tag of 128 bits. The whole header is authenticated too, so a file
  with any changed byte does not open. From outside, that looks the same as a wrong passphrase, and
  the app says so.

A reader refuses a version that it does not know. A new version may change everything after the
first 8 bytes.

## The content

JSON in UTF-8, with two lists:

- `readings`: one object for each saved reading. Its names are the columns of the table `reading` in
  `packages/iching_journal/lib/src/schema.dart`, where they are explained. Besides those, `tags` has
  the stable names of the topics and `texts` has places in the other list, from 0.
- `texts`: the texts that were shown, each one once, with `language`, `name` and `body`.

The counts of the days, the settings and the date of the last backup stay out.

**If the table changes**, a file made before must still restore. Give what is missing its value in
`Journal.restore`, and keep `tools/backup/example.iching` as it is, for the test. Raise the version
only if an older app would misunderstand the new file.

## Restoring

Readings are matched by `id`. The app adds those that it does not have. One that is already there
stays as it is, with the notes on the phone, even if the file has others. It all happens or none of
it does.

## The example

`tools/backup/example.iching` opens with `a montanha não tem pressa` and gives
`tools/backup/example.json`. It has only 20,000 rounds. The two apps must open it, and must make the
very same bytes from the same content, salt and nonce:

- Android: `app/integration_test/phone_test.dart`, on the emulators of `device.yml`.
- iOS: `tools/backup/check.swift`, on the macOS of `ios.yml`.
