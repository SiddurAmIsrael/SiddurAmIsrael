import 'package:siddur_am_israel_chai/domain/entities/tehillim.dart';

/// The customary divisions of Tehillim, as printed in standard editions.
class TehillimSchedule {
  const TehillimSchedule();

  /// First chapter of each day of the month; index 0 is day 1.
  static const _monthStarts = [
    1, 10, 18, 23, 29, 35, 39, 44, 49, 55, //
    60, 66, 69, 72, 77, 79, 83, 88, 90, 97, //
    104, 106, 108, 113, 119, 119, 120, 135, 140, 145,
  ];

  /// First chapter of each day of the week; index 0 is Sunday.
  static const _weekStarts = [1, 30, 51, 73, 90, 107, 120];

  /// Day 25 reads Psalm 119 through the letter ל, day 26 from מ.
  static const _psalm119Split = 96;

  /// The portion for [day] of a Hebrew month with [daysInMonth] days. A
  /// 29-day month completes the book on its last day.
  TehillimPortion forMonthDay(int day, {required int daysInMonth}) {
    if (day == 25) {
      return const TehillimPortion(
          [TehillimPassage(119, toVerse: _psalm119Split)]);
    }
    if (day == 26) {
      return const TehillimPortion(
          [TehillimPassage(119, fromVerse: _psalm119Split + 1)]);
    }
    final isLast = day == daysInMonth || day == _monthStarts.length;
    return TehillimPortion.chapters(
      _monthStarts[day - 1],
      isLast ? TehillimBook.chapterCount : _monthStarts[day] - 1,
    );
  }

  /// The portion for [weekday] in Dart's numbering (Monday 1 … Sunday 7).
  TehillimPortion forWeekday(int weekday) {
    final i = weekday % DateTime.daysPerWeek;
    return TehillimPortion.chapters(
      _weekStarts[i],
      i == _weekStarts.length - 1
          ? TehillimBook.chapterCount
          : _weekStarts[i + 1] - 1,
    );
  }
}
