import 'package:iching_core/iching_core.dart';
import 'package:meta/meta.dart';

import 'day.dart';
import 'tag.dart';

/// Whose coins were thrown.
///
/// The journal stores the [name]: never rename one.
enum Coins {
  /// Those of the app.
  virtual,

  /// The user's own, copied to the screen.
  real,
}

/// One consultation: what the coins said and when. Nothing here can be changed
/// afterwards.
@immutable
final class Consultation {
  /// A consultation made now, [number] of its day.
  ///
  /// [number] is null only when the journal could not count it.
  Consultation({
    required this.reading,
    required this.coins,
    required Moment this.moment,
    required this.number,
  }) : day = moment.day;

  /// An old reading entered again, of which only the [day] is known. The time
  /// and the number are not known, and are not invented.
  const Consultation.old({required this.reading, required this.day})
    : coins = Coins.real,
      moment = null,
      number = null;

  /// The one saved with these values.
  @internal
  const Consultation.saved({
    required this.reading,
    required this.coins,
    required this.day,
    required this.moment,
    required this.number,
  });

  /// The six lines and all that follows from them.
  final Reading reading;

  /// Whose coins.
  final Coins coins;

  /// The local date.
  final Day day;

  /// When Read was pressed, or null for an old reading.
  final Moment? moment;

  /// Which consultation of the day it was, saved or not, from 1.
  final int? number;

  /// Whether it is an old reading entered again.
  bool get isOld => moment == null;
}

/// What the user writes about a reading. It can be changed at any time.
@immutable
final class Remarks {
  /// The [question], the [notes] and the [tags], each possibly empty.
  const Remarks({this.question = '', this.notes = '', this.tags = const {}});

  /// The question.
  final String question;

  /// The user's notes.
  final String notes;

  /// What it is about.
  final Set<Tag> tags;

  @override
  bool operator ==(Object other) =>
      other is Remarks &&
      other.question == question &&
      other.notes == notes &&
      other.tags.length == tags.length &&
      other.tags.containsAll(tags);

  @override
  int get hashCode =>
      Object.hash(question, notes, Object.hashAllUnordered(tags));
}

/// A reading in the journal.
@immutable
final class ReadingRecord {
  /// A record as it is stored.
  @internal
  const ReadingRecord({
    required this.id,
    required this.consultation,
    required this.remarks,
    required this.contentVersion,
    required this.language,
  });

  /// Its name for ever, in this phone and in any backup: 32 random digits.
  final String id;

  /// What cannot change.
  final Consultation consultation;

  /// What the user can change.
  final Remarks remarks;

  /// The version of the texts that were shown.
  final String contentVersion;

  /// The full code of the language they were shown in: `pt-PT`.
  final String language;
}
