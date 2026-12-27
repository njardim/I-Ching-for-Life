/// What a reading is about. The user picks none, one or several.
///
/// The journal stores the [name] of each, never a translated word, so none of
/// these may ever be renamed.
enum Tag {
  /// Family.
  family,

  /// Relationships.
  love,

  /// Friendship.
  friendship,

  /// Career.
  career,

  /// Finance.
  finance,

  /// Business and projects.
  business,

  /// Studies.
  studies,

  /// Home.
  home,

  /// Well-being.
  wellbeing,

  /// Personal growth.
  growth,

  /// Decisions.
  decisions,

  /// Changes.
  change,

  /// Conflicts.
  conflict,

  /// Travel.
  travel,

  /// Creativity.
  creativity,

  /// Spirituality.
  spirituality,
}
