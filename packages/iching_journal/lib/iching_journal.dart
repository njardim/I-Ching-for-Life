/// The journal: the readings the user saves, the number of each consultation in
/// its day, and the search.
///
/// Everything stays in one SQLite file on the phone. Nothing here writes a log,
/// because a question or a note must never appear in one.
library;

export 'src/backup.dart';
export 'src/day.dart';
export 'src/journal.dart';
export 'src/reading_record.dart';
export 'src/search.dart';
export 'src/tag.dart';
