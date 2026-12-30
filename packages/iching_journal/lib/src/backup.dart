import 'dart:convert';
import 'dart:typed_data';

import 'package:meta/meta.dart';

/// Why a file cannot be restored.
enum BackupProblem {
  /// It is not a backup of this app, or its first bytes are damaged.
  notBackup,

  /// A newer version of the app made it.
  newer,

  /// It opened with the passphrase, and what is inside makes no sense.
  damaged,
}

/// The file cannot be restored, and nothing was changed.
final class BackupException implements Exception {
  /// It failed because of [problem].
  const BackupException(this.problem);

  /// Why.
  final BackupProblem problem;

  @override
  String toString() => 'BackupException: ${problem.name}';
}

/// The first bytes of a backup: all that can be read without the passphrase,
/// and what is needed to open the rest with it.
///
/// `docs/backup-format.md` describes the file. The cipher itself belongs to the
/// phone: this class only says how to call it.
@immutable
final class BackupHeader {
  /// A header for a new file. [random] are [randomLength] bytes that were never
  /// used before, from the secure source of the phone.
  BackupHeader.fresh(Uint8List random)
    : this._(
        rounds,
        Uint8List.sublistView(random, 0, _saltLength),
        Uint8List.sublistView(random, _saltLength, randomLength),
      );

  const BackupHeader._(this.iterations, this.salt, this.nonce);

  /// Reads the first bytes of [file].
  ///
  /// Throws a [BackupException] if it is not a backup that this version knows.
  factory BackupHeader.read(Uint8List file) {
    for (var i = 0; i < _mark.length; i++) {
      if (file.length <= i || file[i] != _mark[i]) {
        throw const BackupException(BackupProblem.notBackup);
      }
    }
    if (file.length > _mark.length && file[_mark.length] > _version) {
      throw const BackupException(BackupProblem.newer);
    }
    if (file.length < length + _tagLength || file[_mark.length] != _version) {
      throw const BackupException(BackupProblem.notBackup);
    }
    final iterations = ByteData.sublistView(file).getUint32(_iterationsAt);
    // A made-up file must not keep the phone busy for hours.
    if (iterations == 0 || iterations > _mostRounds) {
      throw const BackupException(BackupProblem.notBackup);
    }
    return BackupHeader._(
      iterations,
      Uint8List.sublistView(file, _saltAt, _nonceAt),
      Uint8List.sublistView(file, _nonceAt, length),
    );
  }

  /// `IChingB`.
  static const List<int> _mark = [0x49, 0x43, 0x68, 0x69, 0x6e, 0x67, 0x42];
  static const int _version = 1;

  static const int _saltLength = 16, _nonceLength = 12, _tagLength = 16;
  static const int _iterationsAt = 8;
  static const int _saltAt = _iterationsAt + 4;
  static const int _nonceAt = _saltAt + _saltLength;

  /// How many bytes the header has.
  static const int length = _nonceAt + _nonceLength;

  /// How many random bytes [BackupHeader.fresh] needs.
  static const int randomLength = _saltLength + _nonceLength;

  /// How many times a new file stirs the passphrase, which makes guessing slow:
  /// what OWASP asks of PBKDF2 with HMAC-SHA256, read on 2026-12-27.
  static const int rounds = 600000;

  static const int _mostRounds = 10000000;

  /// How many times the passphrase is stirred into the key.
  final int iterations;

  /// Makes the same passphrase give another key in every file.
  final Uint8List salt;

  /// The number that the cipher uses once.
  final Uint8List nonce;

  /// The header as it stands in the file. The cipher signs it too, so that
  /// nobody changes it unseen.
  Uint8List get bytes {
    final bytes = Uint8List(length)
      ..setAll(0, _mark)
      ..[_mark.length] = _version
      ..setAll(_saltAt, salt)
      ..setAll(_nonceAt, nonce);
    ByteData.sublistView(bytes).setUint32(_iterationsAt, iterations);
    return bytes;
  }

  /// The whole file: this header and what the cipher made of the content.
  Uint8List fileWith(Uint8List sealed) =>
      (BytesBuilder(copy: false)
            ..add(bytes)
            ..add(sealed))
          .takeBytes();

  /// What the cipher made of the content, in a [file] that has this header.
  Uint8List sealedIn(Uint8List file) => Uint8List.sublistView(file, length);
}

/// A saved reading as it stands in a backup: the columns of the journal by
/// their names, so that nothing is lost on the way, not even a tag that only a
/// newer app knows.
typedef BackupRow = Map<String, Object?>;

/// What a backup holds, before the cipher.
@immutable
final class BackupContent {
  /// These [readings] and the [texts] that they point to.
  const BackupContent({required this.readings, required this.texts});

  /// Reads what [encode] wrote.
  ///
  /// Throws a [BackupException] if it is something else.
  factory BackupContent.decode(Uint8List bytes) {
    try {
      if (jsonDecode(utf8.decode(bytes))
          case {
            'readings': final List<Object?> readings,
            'texts': final List<Object?> texts,
          }
          when [...readings, ...texts].every((row) => row is BackupRow)) {
        return BackupContent(readings: readings.cast(), texts: texts.cast());
      }
    } on FormatException {
      // As below.
    }
    throw const BackupException(BackupProblem.damaged);
  }

  /// One for each reading, with `tags` and `texts` besides the columns. The
  /// latter are places in [texts].
  final List<BackupRow> readings;

  /// The texts that were shown, each one once.
  final List<BackupRow> texts;

  /// The content as bytes.
  Uint8List encode() =>
      utf8.encode(jsonEncode({'readings': readings, 'texts': texts}));
}
