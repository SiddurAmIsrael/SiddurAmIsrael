import 'package:kosher_dart/kosher_dart.dart';

import 'package:siddur_am_israel_chai/core/calendar/hebrew_date.dart';
import 'package:siddur_am_israel_chai/domain/entities/yahrzeit.dart';

/// When a yahrzeit falls.
///
/// * One who died in Adar of an ordinary year is remembered, in a leap year, in
///   Adar II by the Shulchan Aruch and in Adar I by the Rema (או״ח תקס״ח ז׳).
///   The custom of Chabad is to keep both.
/// * The 30th of Cheshvan or Kislev, in a year without one: the first yahrzeit
///   decides (see [JewishAnniversary]); in Edot HaMizrach it is the first of
///   the next month (ילקוט יוסף).
class YahrzeitCalendar {
  const YahrzeitCalendar();

  static AdarCustom customOf(String nusach) => switch (nusach) {
        'edot_mizrach' => AdarCustom.second,
        'chabad' => AdarCustom.both,
        _ => AdarCustom.first,
      };

  /// Whether the choice between the two Adars has a meaning for this date.
  static bool dependsOnAdar({required int year, required int month}) =>
      month == HebrewDate.adar && !HebrewDate.isLeapYear(year);

  /// The days in the Hebrew [year], at noon: one, or two when both Adars are
  /// kept. None until the year after the death.
  List<DateTime> inYear(Yahrzeit y, int year, {required String nusach}) {
    if (year <= y.year) return const [];
    final death = JewishDate.initDate(
      jewishYear: y.year,
      jewishMonth: y.month,
      jewishDayOfMonth: y.day,
    );
    final isShortMonthMovedOn = nusach == 'edot_mizrach' &&
        y.day == 30 &&
        (y.month == HebrewDate.cheshvan || y.month == HebrewDate.kislev);
    if (isShortMonthMovedOn) {
      return [_noon(JewishAnniversary.getBirthdayOrAnniversary(death, year)!)];
    }
    final custom = y.adar ?? customOf(nusach);
    return {
      if (custom != AdarCustom.second)
        _noon(JewishAnniversary.getYahrzeit(death, year)!),
      if (custom != AdarCustom.first)
        _noon(JewishAnniversary.getYahrzeit(death, year,
            adarIIInLeapYear: true)!),
    }.toList();
  }

  /// The first one on [from] or after it.
  DateTime next(Yahrzeit y, DateTime from, {required String nusach}) {
    final start = DateTime(from.year, from.month, from.day, 12);
    var year = HebrewDate.fromGregorian(start).year;
    if (year <= y.year) year = y.year + 1;
    while (true) {
      for (final day in inYear(y, year, nusach: nusach)) {
        if (!day.isBefore(start)) return day;
      }
      year++;
    }
  }

  /// Those of [all] that fall on the civil day of [date].
  List<Yahrzeit> on(
    DateTime date,
    List<Yahrzeit> all, {
    required String nusach,
  }) {
    final day = DateTime(date.year, date.month, date.day, 12);
    final year = HebrewDate.fromGregorian(day).year;
    return [
      for (final y in all)
        if (inYear(y, year, nusach: nusach).contains(day)) y,
    ];
  }

  static DateTime _noon(JewishDate date) {
    final d = date.getGregorianCalendar();
    return DateTime(d.year, d.month, d.day, 12);
  }
}
