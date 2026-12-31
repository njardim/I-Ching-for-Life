import 'package:meta/meta.dart';

import 'day.dart';
import 'reading_record.dart';
import 'tag.dart';

/// What to look for in the journal. An empty search finds everything.
@immutable
final class Search {
  /// Readings that fit everything given.
  const Search({
    this.words = '',
    this.tags = const {},
    this.from,
    this.to,
    this.cast,
    this.transformed,
  });

  /// Words in the question or in the notes, in any order and in any case, with
  /// or without accents. A part of a word is enough.
  final String words;

  /// At least one of these.
  final Set<Tag> tags;

  /// The first day.
  final Day? from;

  /// The last day.
  final Day? to;

  /// The number of the cast hexagram.
  final int? cast;

  /// The number of the transformed hexagram. A stable reading has none.
  final int? transformed;

  /// Whether it finds everything.
  bool get isEmpty =>
      words.trim().isEmpty &&
      tags.isEmpty &&
      from == null &&
      to == null &&
      cast == null &&
      transformed == null;

  /// Those of [records] that fit, in the same order.
  List<ReadingRecord> among(Iterable<ReadingRecord> records) {
    final parts = [
      for (final part in plain(words).split(RegExp(r'\s+')))
        if (part.isNotEmpty) part,
    ];
    return [
      for (final record in records)
        if (_fits(record, parts)) record,
    ];
  }

  bool _fits(ReadingRecord record, List<String> parts) {
    final ReadingRecord(:consultation, :remarks) = record;
    final reading = consultation.reading;
    if (from case final from? when consultation.day.compareTo(from) < 0) {
      return false;
    }
    if (to case final to? when consultation.day.compareTo(to) > 0) return false;
    if (cast != null && reading.cast.number != cast) return false;
    if (transformed != null &&
        (reading.isStable || reading.transformed.number != transformed)) {
      return false;
    }
    if (tags.isNotEmpty && !tags.any(remarks.tags.contains)) return false;
    if (parts.isEmpty) return true;
    final text = plain('${remarks.question}\n${remarks.notes}');
    return parts.every(text.contains);
  }
}

/// [text] in small letters and without accents, so that "decisao" finds
/// "Decisão".
///
/// It knows the letters of the languages of Europe that use the Latin alphabet.
/// Other alphabets are compared as they are, in small letters.
String plain(String text) {
  final result = StringBuffer();
  for (final rune in text.toLowerCase().runes) {
    // Most letters, and none of them has an accent.
    if (rune < 0x80) {
      result.writeCharCode(rune);
      continue;
    }
    // Accents that some keyboards write after the letter.
    if (rune >= 0x300 && rune <= 0x36F) continue;
    final letter = String.fromCharCode(rune);
    result.write(_plain[letter] ?? letter);
  }
  return result.toString();
}

final Map<String, String> _plain = {
  for (final MapEntry(key: plain, value: letters) in const {
    'a': 'àáâãäåāăą',
    'ae': 'æ',
    'c': 'çćĉċč',
    'd': 'ďđð',
    'e': 'èéêëēĕėęě',
    'g': 'ĝğġģ',
    'h': 'ĥħ',
    'i': 'ìíîïĩīĭįı',
    'j': 'ĵ',
    'k': 'ķ',
    'l': 'ĺļľłŀ',
    'n': 'ñńņňŋ',
    'o': 'òóôõöøōŏő',
    'oe': 'œ',
    'r': 'ŕŗř',
    's': 'śŝşšș',
    'ss': 'ß',
    't': 'ţťŧț',
    'th': 'þ',
    'u': 'ùúûüũūŭůűų',
    'w': 'ŵ',
    'y': 'ýÿŷ',
    'z': 'źżž',
    "'": '‘’',
    '"': '“”„«»',
  }.entries)
    for (final letter in letters.split('')) letter: plain,
};
