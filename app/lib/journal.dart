import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:iching_content/iching_content.dart';
import 'package:iching_core/iching_core.dart';
import 'package:iching_journal/iching_journal.dart';

import 'device.dart';

/// Why the journal cannot be shown.
enum JournalProblem {
  /// The phone cannot open the file now.
  closed,

  /// A newer version of the app wrote it.
  newer,
}

/// The phone cannot read or write the journal now. Nothing in it has changed.
final class JournalClosedException implements Exception {
  /// It could not be read or written.
  const JournalClosedException();
}

/// The journal as the pages use it.
///
/// It opens the file when it is first needed and tries again the next time if
/// that fails. A failure never stops a reading and never deletes anything: the
/// methods say that they failed, and the page tells the user.
class JournalBook extends ChangeNotifier {
  JournalBook._(this._folder);

  /// The journal in the private folder of the app on [device].
  static Future<JournalBook> on(Device device) async {
    String? folder;
    try {
      folder = await device.journalFolder();
    } on PlatformException {
      // The app opens all the same, and the journal page says what happened.
    }
    return JournalBook._(folder == null ? null : Directory(folder));
  }

  final Directory? _folder;
  Journal? _journal;
  List<ReadingRecord>? _records;

  Directory get _place =>
      _folder ?? (throw const FileSystemException('No folder for the journal'));

  Journal get _opened => _journal ??= Journal.open('${_place.path}/journal.db');

  /// Every saved reading, the latest first, or why they cannot be shown.
  (List<ReadingRecord>, JournalProblem?) get records {
    try {
      return (_records ??= _opened.records(), null);
    } on NewerJournalException {
      return (const [], JournalProblem.newer);
    } on Exception {
      return (const [], JournalProblem.closed);
    }
  }

  /// The number in its day of a consultation made at [now], or null if the
  /// journal cannot count.
  int? count(Moment now) => _try(() => _opened.countConsultation(now));

  /// Forgets the counts that are no longer needed.
  void tidy(Moment now) => _try(() => _opened.forgetOldCounts(now.day));

  /// Saves [consultation] with the [texts] it was read in. Null if it failed.
  ReadingRecord? save(
    Consultation consultation,
    Remarks remarks, {
    required Moment now,
    required String contentVersion,
    required Library texts,
  }) => _changed(
    () => _opened.save(
      consultation,
      remarks,
      now: now,
      contentVersion: contentVersion,
      language: texts.language.code,
      texts: textsOfReading(consultation.reading, texts),
    ),
  );

  /// Changes what the user wrote about a reading. False if it failed.
  bool change(String id, Remarks remarks, {required Moment now}) =>
      _changed(() {
        _opened.change(id, remarks, now: now);
        return true;
      }) ??
      false;

  /// Deletes a reading. False if it failed.
  bool delete(String id) =>
      _changed(() {
        _opened.delete(id);
        return true;
      }) ??
      false;

  /// The texts that were shown with a reading, or null if they cannot be read.
  Map<String, String>? textsOf(String id) => _try(() => _opened.textsOf(id));

  /// Everything that a backup keeps.
  ///
  /// Throws a [JournalClosedException] if it cannot be read.
  BackupContent backUp() =>
      _try(() => _opened.backUp()) ?? (throw const JournalClosedException());

  /// Adds the readings of [content] that are not here, and says how many there
  /// were of each kind.
  ///
  /// Throws a [BackupException] if it makes no sense, and a
  /// [JournalClosedException] if the phone cannot write it.
  ({int added, int known}) restore(BackupContent content) =>
      _changed(() => _opened.restore(content)) ??
      (throw const JournalClosedException());

  /// Deletes the readings, the counts and the file itself, even one that this
  /// version of the app cannot read. False if it failed.
  bool deleteAll() {
    // While it opens, what it held is overwritten first.
    _try(() => _opened.deleteAll());
    return _changed(() {
          _journal?.close();
          _journal = null;
          _records = null;
          for (final file in _place.listSync()) {
            file.deleteSync(recursive: true);
          }
          return true;
        }) ??
        false;
  }

  T? _changed<T>(T Function() work) {
    final result = _try(work);
    if (result != null) {
      _records = null;
      notifyListeners();
    }
    return result;
  }

  static T? _try<T>(T Function() work) {
    try {
      return work();
    } on BackupException {
      // It is the file that is wrong, not the journal.
      rethrow;
    } on Exception {
      return null;
    }
  }

  @override
  void dispose() {
    _journal?.close();
    super.dispose();
  }
}

/// The texts of [library] that a [reading] shows, for the journal to keep.
Map<String, String> textsOfReading(Reading reading, Library library) =>
    library.snapshot(
      hexagrams: {reading.cast.number, reading.transformed.number},
      trigrams: {reading.cast.lower.name, reading.cast.upper.name},
    );
