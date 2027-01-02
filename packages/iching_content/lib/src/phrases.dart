import 'models.dart';

/// Every phrase of the interface, by its key in `interface.json`.
///
/// Words between braces, such as `{n}`, are filled in when shown.
// The names say it all; a comment for each would only repeat them.
// ignore_for_file: public_member_api_docs
enum Phrase {
  // Shared
  back,
  next,
  skip,
  hexagram,
  hexagramPage,
  readingPage,
  line,
  allLines,
  dateFormat,
  listAnd,
  // Question
  contents,
  askTitle,
  askField,
  askHelp,
  askHow,
  askLength,
  virtualCoins,
  realCoins,
  begin,
  // Cast
  tapThrow1,
  tapThrow2,
  tapThrow3,
  tapThrow4,
  tapThrow5,
  tapThrow6,
  shakeToo,
  sum,
  oldYin,
  youngYang,
  youngYin,
  oldYang,
  read,
  throwCoins,
  coinYin,
  coinYang,
  coinEmpty,
  coinRule,
  yinSide,
  yinSideMarks,
  yangSide,
  yangSideMarks,
  realHelp,
  realPrevious,
  realNext,
  oldReading,
  oldReadingHelp,
  oldReadingDate,
  monthBefore,
  monthAfter,
  leaveCastTitle,
  leaveCastText,
  leaveCastYes,
  leaveCastNo,
  // Reading
  prevailsLine,
  prevailsJudgement,
  prevailsTransformed,
  prevailsAllLines,
  lineChanges,
  lineChangesAndPrevails,
  linePrevails,
  stable,
  castHexagram,
  hexagramLines,
  linesThatChange,
  changingLines,
  transformedHexagram,
  openHexagram,
  trigrams,
  judgement,
  image,
  meaning,
  showChinese,
  hideChinese,
  threeQuestions,
  lowerTrigram,
  upperTrigram,
  notWritten,
  dateOfReading,
  finish,
  leaveTitle,
  leaveText,
  leaveYes,
  leaveNo,
  // Journal
  journal,
  save,
  saveTitle,
  saved,
  saveFailed,
  journalClosed,
  journalNewer,
  journalEmpty,
  timeFormat,
  dateAndTime,
  numberOfDay,
  question,
  notes,
  notesField,
  topics,
  topicsHelp,
  tagFamily,
  tagLove,
  tagFriendship,
  tagCareer,
  tagFinance,
  tagBusiness,
  tagStudies,
  tagHome,
  tagWellbeing,
  tagGrowth,
  tagDecisions,
  tagChange,
  tagConflict,
  tagTravel,
  tagCreativity,
  tagSpirituality,
  noQuestion,
  edit,
  editTitle,
  delete,
  deleteTitle,
  deleteText,
  deleteNo,
  leaveEditTitle,
  leaveEditText,
  leaveEditYes,
  leaveEditNo,
  textThen,
  textThenNote,
  textNow,
  searchField,
  filters,
  clearFilters,
  found,
  nothingFound,
  anyHexagram,
  chooseHexagram,
  dateFrom,
  dateTo,
  anyDate,
  // Share
  shareAsImage,
  shareAsText,
  shareQuestion,
  shareNever,
  shareFailed,
  // Contents and settings
  allHexagrams,
  learn,
  settings,
  about,
  licences,
  language,
  followSystem,
  hexagramText,
  ourText,
  translations,
  compareTranslations,
  theChinese,
  theme,
  themeDay,
  themeNight,
  textSize,
  textNormal,
  textLarge,
  sound,
  touch,
  faster,
  shake,
  sourceNotes,
  sourceNotesHelp,
  lock,
  lockHelp,
  lockNoCode,
  unlock,
  unlockReason,
  // Backup and deleting
  backup,
  backupLast,
  backupNever,
  backupHelp,
  backupCloud,
  backupMake,
  backupRestore,
  backupEmpty,
  backupNotice,
  passphrase,
  passphraseTitle,
  passphraseHelp,
  passphraseWarning,
  passphraseAgain,
  passphraseShow,
  passphraseShort,
  passphraseDiffers,
  backupCreate,
  backupWorking,
  backupMade,
  backupFailed,
  restoreTitle,
  restoreHelp,
  restoreYes,
  restoreWorking,
  restoreWrong,
  restoreAdded,
  restoreKnown,
  restoreNotBackup,
  restoreNewer,
  restoreFailed,
  erase,
  eraseTitle,
  eraseText,
  eraseFailed,
  // About
  sourceNote,
  version,
  // Text editing, by the names of the system
  copy,
  cut,
  paste,
  selectAll,
  lookUp,
  searchWeb,
  share,
  unselected,
  moveToStart,
  moveToEnd,
  moveUp,
  moveDown,
  moveLeft,
  moveRight,
}

/// The words of the interface in one language.
final class Phrases {
  /// Reads `interface.json`.
  Phrases.fromJson(Json json)
    : _phrases = {
        for (final MapEntry(:key, :value) in (json['phrases']! as Json).entries)
          Phrase.values.byName(key): value! as String,
      },
      months = List.unmodifiable((json['months']! as List).cast<String>()),
      weekdays = List.unmodifiable((json['weekdays']! as List).cast<String>()),
      weekdayInitials = List.unmodifiable(
        (json['weekdayInitials']! as List).cast<String>(),
      );

  final Map<Phrase, String> _phrases;

  /// January to December, as written inside a date.
  final List<String> months;

  /// Monday to Sunday.
  final List<String> weekdays;

  /// Monday to Sunday, for the head of a calendar.
  final List<String> weekdayInitials;

  /// The phrase with its [values] filled in.
  String call(Phrase phrase, [Map<String, Object> values = const {}]) {
    var text = _phrases[phrase]!;
    for (final MapEntry(:key, :value) in values.entries) {
      text = text.replaceAll('{$key}', '$value');
    }
    return text;
  }

  /// A date in words.
  String date(DateTime day) => this(Phrase.dateFormat, {
    'day': day.day,
    'month': months[day.month - 1],
    'year': day.year,
  });

  /// A time of the day, on a clock of 24 hours.
  String time(DateTime time) => this(Phrase.timeFormat, {
    'hour': '${time.hour}'.padLeft(2, '0'),
    'minute': '${time.minute}'.padLeft(2, '0'),
  });

  /// A date in words and its time.
  String dateAndTime(DateTime time) =>
      this(Phrase.dateAndTime, {'date': date(time), 'time': this.time(time)});

  /// `3`, `3 and 5`, `1, 3 and 5`.
  String list(List<Object> items) => items.length < 2
      ? items.join()
      : '${items.take(items.length - 1).join(', ')}'
            ' ${this(Phrase.listAnd)} ${items.last}';
}
