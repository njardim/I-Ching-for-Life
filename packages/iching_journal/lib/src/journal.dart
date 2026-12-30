import 'package:iching_core/iching_core.dart';
import 'package:meta/meta.dart';
import 'package:sqlite3/sqlite3.dart';

import 'backup.dart';
import 'day.dart';
import 'reading_record.dart';
import 'schema.dart';
import 'tag.dart';

/// The file was written by a newer version of the app. It is left as it is.
final class NewerJournalException implements Exception {
  /// The file has [version] of the schema.
  const NewerJournalException(this.version);

  /// The version found.
  final int version;

  @override
  String toString() => 'The journal has version $version, newer than this app';
}

/// The saved readings and the count of each day.
///
/// Every change is one transaction: it happens whole or not at all. Any method
/// throws a [SqliteException] when the phone cannot read or write, for example
/// because it is full.
final class Journal {
  /// Opens the journal in the file at [path], and makes it if there is none.
  ///
  /// Throws a [NewerJournalException] if a newer app wrote it.
  factory Journal.open(String path) => Journal._(sqlite3.open(path));

  /// A journal that is gone when it closes.
  factory Journal.inMemory() => Journal._(sqlite3.openInMemory());

  Journal._(this._database) {
    try {
      _database
        ..execute('PRAGMA foreign_keys = ON')
        // What the user deletes is overwritten, not only forgotten.
        ..execute('PRAGMA secure_delete = ON');
      _migrate();
    } on Object {
      _database.close();
      rethrow;
    }
  }

  final Database _database;

  void _migrate() {
    final version = _database.userVersion;
    if (version > migrations.length) throw NewerJournalException(version);
    for (var next = version; next < migrations.length; next++) {
      _change(() {
        _database
          ..execute(migrations[next])
          ..userVersion = next + 1;
      });
    }
  }

  /// Closes the file.
  void close() => _database.close();

  /// Counts a consultation made at [now] and gives its number in that day.
  ///
  /// Only the last days are kept: see [forgetOldCounts].
  int countConsultation(Moment now) => _change(() {
    forgetOldCounts(now.day);
    final day = '${now.day}';
    // The saved readings count too: a backup may bring some from another phone.
    final last =
        _database.select(
              'SELECT max('
              'coalesce((SELECT count FROM day_count WHERE day = ?1), 0), '
              'coalesce((SELECT max(number) FROM reading WHERE day = ?1), 0)'
              ') AS last',
              [day],
            ).single['last']!
            as int;
    _database.execute(
      'INSERT INTO day_count (day, count) VALUES (?1, ?2) '
      'ON CONFLICT (day) DO UPDATE SET count = ?2',
      [day, last + 1],
    );
    return last + 1;
  });

  /// Forgets the counts of more than two days before [today].
  ///
  /// Days after [today] stay: the clock was set back, and their numbers must not
  /// start again.
  void forgetOldCounts(Day today) => _database.execute(
    'DELETE FROM day_count WHERE day < ?',
    ['${today.plus(-2)}'],
  );

  /// Saves [consultation] and gives its record.
  ///
  /// [texts] are the texts that were shown, by a name for each. A text that is
  /// already in the journal is not stored twice.
  ReadingRecord save(
    Consultation consultation,
    Remarks remarks, {
    required Moment now,
    required String contentVersion,
    required String language,
    required Map<String, String> texts,
  }) => _change(() {
    final id =
        _database.select('SELECT lower(hex(randomblob(16))) AS id').single['id']
            as String;
    final moment = consultation.moment;
    _database.execute(
      'INSERT INTO reading (id, day, made_at, utc_offset, number, coins, '
      'lines, question, notes, content_version, language, changed_at) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        id,
        '${consultation.day}',
        moment?.utc.millisecondsSinceEpoch,
        moment?.offset.inMinutes,
        consultation.number,
        consultation.coins.name,
        consultation.reading.lines.map((line) => line.number).join(),
        remarks.question,
        remarks.notes,
        contentVersion,
        language,
        now.utc.millisecondsSinceEpoch,
      ],
    );
    _saveTags(id, remarks.tags);
    for (final MapEntry(key: name, value: body) in texts.entries) {
      _database.execute(
        'INSERT INTO reading_text (reading, text) VALUES (?, ?)',
        [id, _textId(language, name, body)],
      );
    }
    return ReadingRecord(
      id: id,
      consultation: consultation,
      remarks: remarks,
      contentVersion: contentVersion,
      language: language,
    );
  });

  int _textId(String language, String name, String body) {
    final same = _database.select(
      'SELECT id FROM text WHERE language = ? AND name = ? AND body = ?',
      [language, name, body],
    );
    if (same.isNotEmpty) return same.first['id'] as int;
    _database.execute(
      'INSERT INTO text (language, name, body) VALUES (?, ?, ?)',
      [language, name, body],
    );
    return _database.lastInsertRowId;
  }

  void _saveTags(String id, Set<Tag> tags) {
    // One that a newer app gave and this one does not know stays.
    for (final tag in Tag.values) {
      _database.execute(
        tags.contains(tag)
            ? 'INSERT OR IGNORE INTO reading_tag (reading, tag) VALUES (?, ?)'
            : 'DELETE FROM reading_tag WHERE reading = ? AND tag = ?',
        [id, tag.name],
      );
    }
  }

  /// Every saved reading, the latest first. In a day, those whose time is not
  /// known come last, and what cannot be told apart is in the order of saving.
  List<ReadingRecord> records() {
    final known = Tag.values.asNameMap();
    final tags = <String, Set<Tag>>{};
    for (final row in _database.select('SELECT * FROM reading_tag')) {
      if (known[row['tag']] case final tag?) {
        (tags[row['reading'] as String] ??= {}).add(tag);
      }
    }
    return [
      for (final row in _database.select(
        'SELECT * FROM reading '
        'ORDER BY day DESC, made_at DESC NULLS LAST, rowid DESC',
      ))
        _record(row, tags[row['id']] ?? const {}),
    ];
  }

  static ReadingRecord _record(Row row, Set<Tag> tags) {
    final madeAt = row['made_at'] as int?;
    return ReadingRecord(
      id: row['id'] as String,
      consultation: Consultation.saved(
        reading: Reading.fromNumbers(
          (row['lines'] as String).split('').map(int.parse),
        ),
        coins: Coins.values.byName(row['coins'] as String),
        day: Day.parse(row['day'] as String),
        moment: madeAt == null
            ? null
            : Moment(
                DateTime.fromMillisecondsSinceEpoch(madeAt),
                offset: Duration(minutes: row['utc_offset'] as int),
              ),
        number: row['number'] as int?,
      ),
      remarks: Remarks(
        question: row['question'] as String,
        notes: row['notes'] as String,
        tags: tags,
      ),
      contentVersion: row['content_version'] as String,
      language: row['language'] as String,
    );
  }

  /// The texts shown when the reading [id] was saved, by name.
  Map<String, String> textsOf(String id) => {
    for (final row in _database.select(
      'SELECT name, body FROM text '
      'JOIN reading_text ON reading_text.text = text.id '
      'WHERE reading = ?',
      [id],
    ))
      row['name'] as String: row['body'] as String,
  };

  /// Replaces what the user wrote about the reading [id].
  void change(String id, Remarks remarks, {required Moment now}) => _change(() {
    _database.execute(
      'UPDATE reading SET question = ?, notes = ?, changed_at = ? '
      'WHERE id = ?',
      [remarks.question, remarks.notes, now.utc.millisecondsSinceEpoch, id],
    );
    if (_database.updatedRows != 1) {
      throw ArgumentError.value(id, 'id', 'Not in the journal');
    }
    _saveTags(id, remarks.tags);
  });

  /// Deletes the reading [id] for good, with the texts that no other one shows.
  void delete(String id) => _change(() {
    _database
      ..execute('DELETE FROM reading WHERE id = ?', [id])
      ..execute(
        'DELETE FROM text WHERE id NOT IN (SELECT text FROM reading_text)',
      );
  });

  /// Deletes everything for good: the readings and the counts of the days.
  void deleteAll() => _change(() {
    // The tags and the ties to the texts go with the readings.
    for (final table in const ['reading', 'text', 'day_count']) {
      _database.execute('DELETE FROM $table');
    }
  });

  static const List<String> _columns = [
    'id',
    'day',
    'made_at',
    'utc_offset',
    'number',
    'coins',
    'lines',
    'question',
    'notes',
    'content_version',
    'language',
    'changed_at',
  ];

  /// Every saved reading with the texts it showed, for a backup. The counts of
  /// the days stay out: they matter for two days, on this phone.
  BackupContent backUp() {
    final texts = <BackupRow>[];
    final places = <int, int>{};
    for (final row in _database.select('SELECT * FROM text ORDER BY id')) {
      places[row['id'] as int] = texts.length;
      texts.add({
        'language': row['language'],
        'name': row['name'],
        'body': row['body'],
      });
    }
    List<Object?> of(String id, String table, String column) => [
      for (final row in _database.select(
        'SELECT $column FROM $table WHERE reading = ? ORDER BY $column',
        [id],
      ))
        row[column],
    ];
    return BackupContent(
      texts: texts,
      readings: [
        // In the order of saving, which a restored journal then keeps.
        for (final row in _database.select(
          'SELECT ${_columns.join(', ')} FROM reading ORDER BY rowid',
        ))
          {
            ...row,
            'tags': of(row['id'] as String, 'reading_tag', 'tag'),
            'texts': [
              for (final text in of(
                row['id'] as String,
                'reading_text',
                'text',
              ))
                places[text],
            ],
          },
      ],
    );
  }

  /// Adds the readings of [content] that are not in the journal, and says how
  /// many there were of each kind. One that is already here stays as it is, even
  /// if the backup has other notes for it: a restore never takes anything away.
  ///
  /// Throws a [BackupException] if anything in it makes no sense, and then
  /// nothing is added.
  ({int added, int known}) restore(BackupContent content) {
    try {
      return _change(() {
        final here = {
          for (final row in _database.select('SELECT id FROM reading'))
            row['id'],
        };
        final texts = <int, int>{};
        var added = 0;
        for (final row in content.readings) {
          final id = row['id'];
          if (here.contains(id)) continue;
          if (!_canBeSaved(row)) {
            throw const BackupException(BackupProblem.damaged);
          }
          _database.execute(
            'INSERT INTO reading (${_columns.join(', ')}) '
            'VALUES (${List.filled(_columns.length, '?').join(', ')})',
            [for (final column in _columns) row[column]],
          );
          for (final tag in _list<String>(row['tags'])) {
            _database.execute(
              'INSERT INTO reading_tag (reading, tag) VALUES (?, ?)',
              [id, tag],
            );
          }
          for (final place in _list<int>(row['texts'])) {
            _database.execute(
              'INSERT INTO reading_text (reading, text) VALUES (?, ?)',
              [id, texts[place] ??= _restoreText(content.texts, place)],
            );
          }
          added++;
        }
        // What cannot be read again must not stay.
        records();
        return (added: added, known: content.readings.length - added);
      });
    } on SqliteException catch (error) {
      const refused = {SqlError.SQLITE_CONSTRAINT, SqlError.SQLITE_MISMATCH};
      // Anything else is the phone's: it may be full.
      if (!refused.contains(error.resultCode)) rethrow;
    } on FormatException {
      // A day or a line that does not exist.
    }
    throw const BackupException(BackupProblem.damaged);
  }

  /// Whether the values of [row] are of kinds that the tables may take. Then
  /// the tables themselves say whether each one makes sense.
  static bool _canBeSaved(BackupRow row) => _columns.every(
    (column) => switch (row[column]) {
      // Beyond this there is no date.
      final int value => value.abs() <= 8640000000000000,
      null || String() => true,
      _ => false,
    },
  );

  int _restoreText(List<BackupRow> texts, int place) {
    final text = place < 0 ? null : texts.elementAtOrNull(place);
    if (text case {
      'language': final String language,
      'name': final String name,
      'body': final String body,
    }) {
      return _textId(language, name, body);
    }
    throw const BackupException(BackupProblem.damaged);
  }

  static List<T> _list<T>(Object? value) {
    if (value case final List<Object?> list when list.every((e) => e is T)) {
      return list.cast();
    }
    throw const BackupException(BackupProblem.damaged);
  }

  T _change<T>(T Function() work) {
    _database.execute('BEGIN IMMEDIATE');
    try {
      final result = work();
      _database.execute('COMMIT');
      return result;
    } on Object {
      // A full phone may already have undone it by itself.
      if (!_database.autocommit) _database.execute('ROLLBACK');
      rethrow;
    }
  }

  /// The database itself, for tests only.
  @visibleForTesting
  Database get database => _database;
}
