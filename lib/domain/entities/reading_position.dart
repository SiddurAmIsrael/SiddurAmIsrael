import 'package:siddur_am_israel_chai/domain/entities/tehillim.dart';

/// Where the reader stopped inside a daily prayer.
class PrayerPosition {
  const PrayerPosition({
    required this.section,
    required this.fraction,
    required this.savedAt,
  });

  /// Name of the section that was on screen; empty before the first one.
  final String section;

  /// How far through the whole prayer, from 0 to 1.
  final double fraction;
  final DateTime savedAt;

  /// A prayer is resumed only while it is still the same one: tomorrow's
  /// Shacharit starts from the beginning.
  static const _validFor = Duration(hours: 3);

  bool isWorthResuming(DateTime now) {
    final age = now.difference(savedAt);
    return !age.isNegative &&
        age <= _validFor &&
        fraction > started &&
        fraction < finished;
  }

  /// Up to here the reader has not really begun.
  static const started = 0.02;

  /// From here on the prayer counts as read to its end.
  static const finished = 0.97;
}

/// Where the reader stopped in Tehillim.
class TehillimBookmark {
  const TehillimBookmark({
    required this.title,
    required this.portion,
    this.index = 0,
    this.openingId,
    this.closingId,
  });

  final String title;
  final TehillimPortion portion;

  /// The passage of [portion] that was on screen.
  final int index;

  /// Templates of the prayers around the psalms, as in תיקון הכללי.
  final String? openingId;
  final String? closingId;

  TehillimPassage get passage => portion.passages[index];
}
