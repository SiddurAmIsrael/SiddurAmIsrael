import 'package:kosher_dart/kosher_dart.dart';

import 'package:siddur_am_israel_chai/core/calendar/hebrew_date.dart';
import 'package:siddur_am_israel_chai/domain/entities/avot_season.dart';

/// Which chapters of Pirkei Avot are read on a Shabbat of the summer
/// (רמ"א או"ח רצ"ב ב': "אומרים פרקי אבות בקיץ... וכל מקום לפי מנהגו").
///
/// * One chapter on each of the six Shabbatot before Shavuot, so that the sixth,
///   Kinyan Torah, comes just before the giving of the Torah. In Israel, when
///   the day after Pesach is a Shabbat, this starts a week later, together with
///   the communities abroad.
/// * Then, where the custom goes on to Rosh Hashanah, three more rounds. The
///   last Shabbatot have two chapters each, so that the last round is finished.
/// * Ashkenaz and Sfard do not read it on a Shabbat that is the eighth or the
///   ninth of Av (רמ"א או"ח תקנ"ג ב'); the round goes on a week later.
class PirkeiAvotSchedule {
  const PirkeiAvotSchedule();

  static const chapterCount = 6;
  static const _roundsAfterShavuot = 3;

  /// Edot HaMizrach mostly read it only until Shavuot.
  static AvotSeason customOf(String nusach) => nusach == 'edot_mizrach'
      ? AvotSeason.untilShavuot
      : AvotSeason.untilRoshHashana;

  /// The chapters of the first Shabbat on [day] or after it; none out of season.
  List<int> forShabbatOf(
    DateTime day, {
    required AvotSeason season,
    required String nusach,
    required bool inIsrael,
  }) {
    final noon = DateTime(day.year, day.month, day.day, 12);
    final shabbat = _onOrAfter(noon);
    final year = HebrewDate.fromGregorian(shabbat).year;
    final shavuot = _date(year, HebrewDate.sivan, 6);

    final lastBefore = _plus(_onOrAfter(shavuot), -7);
    final weeksBefore = _weeks(shabbat, lastBefore);
    if (weeksBefore >= 0) {
      final chapter = chapterCount - weeksBefore;
      return chapter >= 1 ? [chapter] : const [];
    }
    if (season == AvotSeason.untilShavuot) return const [];

    final skipsAv = nusach == 'ashkenaz' || nusach == 'sfard';
    final end = _date(year, HebrewDate.elul, 29);
    final shabbatot = <DateTime>[];
    var s = _onOrAfter(_plus(shavuot, inIsrael ? 1 : 2));
    for (; !s.isAfter(end); s = _plus(s, 7)) {
      final date = HebrewDate.fromGregorian(s);
      final isMourning = date.month == HebrewDate.av &&
          (date.day == 8 || date.day == 9);
      if (!(skipsAv && isMourning)) shabbatot.add(s);
    }
    final index = shabbatot.indexOf(shabbat);
    if (index < 0) return const [];

    const all = _roundsAfterShavuot * chapterCount;
    final singles = 2 * shabbatot.length - all;
    int chapter(int i) => i % chapterCount + 1;
    if (index < singles) return [chapter(index)];
    final first = singles + 2 * (index - singles);
    return [chapter(first), chapter(first + 1)];
  }

  static DateTime _date(int year, int month, int day) {
    final d = JewishDate.initDate(
      jewishYear: year,
      jewishMonth: month,
      jewishDayOfMonth: day,
    ).getGregorianCalendar();
    return DateTime(d.year, d.month, d.day, 12);
  }

  /// Whole days are added to the date, which a change of the clock cannot move.
  static DateTime _plus(DateTime d, int days) =>
      DateTime(d.year, d.month, d.day + days, 12);

  static DateTime _onOrAfter(DateTime d) =>
      _plus(d, (DateTime.saturday - d.weekday) % 7);

  static int _weeks(DateTime from, DateTime to) =>
      ((to.difference(from).inHours / 24).round() / 7).round();
}
