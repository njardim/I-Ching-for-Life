/// The steps that make the journal, in order. The file remembers how many it
/// has (`user_version`), and [migrations] beyond those run when it opens.
///
/// A step that was in a published version, or in one the owner tried, never
/// changes: add a new one, and a file made by the version before it to
/// `test/files/`.
const List<String> migrations = [_first];

const _first = '''
CREATE TABLE reading (
  id TEXT NOT NULL PRIMARY KEY,
  -- The local date, 2026-12-27.
  day TEXT NOT NULL CHECK (day GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
  -- Milliseconds since 1970, UTC, and minutes ahead of UTC. Both are null for
  -- an old reading, whose time is not known.
  made_at INTEGER,
  utc_offset INTEGER,
  -- Which consultation of the day, or null when not known.
  number INTEGER CHECK (number >= 1),
  coins TEXT NOT NULL CHECK (coins IN ('virtual', 'real')),
  -- The six values from the bottom to the top: 778876.
  lines TEXT NOT NULL CHECK (lines GLOB '[6-9][6-9][6-9][6-9][6-9][6-9]'),
  question TEXT NOT NULL,
  notes TEXT NOT NULL,
  content_version TEXT NOT NULL,
  language TEXT NOT NULL,
  -- When the user last wrote the question, the notes or the tags.
  changed_at INTEGER NOT NULL,
  CHECK ((made_at IS NULL) = (utc_offset IS NULL))
) STRICT;

CREATE INDEX reading_by_day ON reading (day);

CREATE TABLE reading_tag (
  reading TEXT NOT NULL REFERENCES reading (id) ON DELETE CASCADE,
  tag TEXT NOT NULL,
  PRIMARY KEY (reading, tag)
) STRICT, WITHOUT ROWID;

-- The texts as they were shown, each one stored once.
CREATE TABLE text (
  id INTEGER NOT NULL PRIMARY KEY,
  language TEXT NOT NULL,
  name TEXT NOT NULL,
  body TEXT NOT NULL
) STRICT;

CREATE INDEX text_by_name ON text (language, name);

CREATE TABLE reading_text (
  reading TEXT NOT NULL REFERENCES reading (id) ON DELETE CASCADE,
  text INTEGER NOT NULL REFERENCES text (id),
  PRIMARY KEY (reading, text)
) STRICT, WITHOUT ROWID;

CREATE INDEX reading_text_by_text ON reading_text (text);

-- How many consultations each of the last days had, saved or not.
CREATE TABLE day_count (
  day TEXT NOT NULL PRIMARY KEY,
  count INTEGER NOT NULL CHECK (count >= 1)
) STRICT, WITHOUT ROWID;
''';
