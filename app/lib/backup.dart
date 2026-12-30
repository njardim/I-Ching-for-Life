import 'package:flutter/services.dart';
import 'package:iching_journal/iching_journal.dart';

import 'device.dart';
import 'journal.dart';
import 'settings.dart';

/// Makes the backup of the journal and brings one back.
///
/// The phone does the cipher and shows the page where the user chooses the
/// file. `docs/backup-format.md` describes the file.
final class Backups {
  /// Backups of [_journal] with the help of [_device].
  const Backups(this._device, this._journal, this._settings);

  /// The fewest characters of a new passphrase.
  static const int shortestPassphrase = 12;

  /// The largest file that is read: many times what a full life would write.
  static const int largestFile = 64 * 1024 * 1024;

  final Device _device;
  final JournalBook _journal;
  final Settings _settings;

  /// Encrypts the journal with [passphrase] and lets the user choose where the
  /// file goes. False if they gave up.
  ///
  /// Throws a [PlatformException] or a [JournalClosedException] if it failed,
  /// and then there is no file.
  Future<bool> make(String passphrase, {required Day today}) async {
    final content = _journal.backUp();
    final header = BackupHeader.fresh(
      await _device.randomBytes(BackupHeader.randomLength),
    );
    final sealed = await _device.seal(
      header,
      _clean(passphrase),
      content.encode(),
    );
    final kept = await _device.keepFile(
      'i-ching-$today.iching',
      header.fileWith(sealed),
    );
    if (kept) _settings.lastBackup = today;
    return kept;
  }

  /// The backup that the user chooses, or null if they gave up.
  ///
  /// Throws a [BackupException] if the file is something else, and a
  /// [PlatformException] if it cannot be read.
  Future<Uint8List?> pick() async {
    try {
      final file = await _device.pickFile(largestFile);
      if (file != null) BackupHeader.read(file);
      return file;
    } on PlatformException catch (error) {
      if (error.code != 'large') rethrow;
      throw const BackupException(BackupProblem.notBackup);
    }
  }

  /// Adds to the journal the readings of [file] that are not there, and says how
  /// many there were of each kind. Null if [passphrase] does not open it, or if
  /// it is damaged: nobody can tell one from the other.
  ///
  /// Throws a [BackupException], a [PlatformException] or a
  /// [JournalClosedException] if it failed. The journal is then as it was.
  Future<({int added, int known})?> restore(
    Uint8List file,
    String passphrase,
  ) async {
    final header = BackupHeader.read(file);
    final content = await _device.unseal(
      header,
      _clean(passphrase),
      header.sealedIn(file),
    );
    if (content == null) return null;
    return _journal.restore(BackupContent.decode(content));
  }

  /// Keyboards add spaces that nobody sees.
  static String _clean(String passphrase) => passphrase.trim();
}
