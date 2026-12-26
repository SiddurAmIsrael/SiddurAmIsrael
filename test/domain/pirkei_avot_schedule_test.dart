import 'package:flutter_test/flutter_test.dart';
import 'package:kosher_dart/kosher_dart.dart';

import 'package:siddur_am_israel_chai/core/calendar/hebrew_date.dart';
import 'package:siddur_am_israel_chai/domain/entities/avot_season.dart';
import 'package:siddur_am_israel_chai/domain/services/pirkei_avot_schedule.dart';

void main() {
  const schedule = PirkeiAvotSchedule();

  List<int> on(
    DateTime day, {
    String nusach = 'ashkenaz',
    AvotSeason season = AvotSeason.untilRoshHashana,
    bool inIsrael = true,
  }) =>
      schedule.forShabbatOf(day,
          season: season, nusach: nusach, inIsrael: inIsrael);

  /// Every Shabbat of the civil [year] with its chapters.
  Map<DateTime, List<int>> yearOf(
    int year, {
    String nusach = 'chabad',
    bool inIsrael = true,
  }) =>
      {
        for (var d = DateTime(year, 1, 1, 12);
            d.year == year;
            d = DateTime(d.year, d.month, d.day + 1, 12))
          if (d.weekday == DateTime.saturday)
            d: on(d, nusach: nusach, inIsrael: inIsrael),
      };

  test('in Israel the rounds begin at Naso, Pinchas and Shoftim', () {
    // The known sign of the rounds, נפ"ש, in the years when Naso is read after
    // Shavuot.
    var years = 0;
    for (var year = 2025; year < 2045; year++) {
      final byParsha = {
        for (final MapEntry(key: day, value: chapters) in yearOf(year).entries)
          (JewishCalendar.fromDateTime(day)..inIsrael = true).getParshah():
              (day, chapters),
      };
      final naso = HebrewDate.fromGregorian(byParsha[Parsha.NASSO]!.$1);
      if (naso.month != HebrewDate.sivan || naso.day <= 6) continue;
      years++;
      for (final p in [Parsha.NASSO, Parsha.PINCHAS, Parsha.SHOFTIM]) {
        expect(byParsha[p]!.$2, [1], reason: '$p $year');
      }
    }
    expect(years, greaterThan(12));
  });

  test('four whole rounds from Pesach to Rosh Hashanah, in order', () {
    for (final nusach in ['ashkenaz', 'chabad']) {
      for (final inIsrael in [true, false]) {
        for (var year = 2025; year < 2045; year++) {
          final read = yearOf(year, nusach: nusach, inIsrael: inIsrael)
              .values
              .expand((c) => c);
          expect(read, [for (var r = 0; r < 4; r++) ...[1, 2, 3, 4, 5, 6]],
              reason: '$nusach $year, in Israel: $inIsrael');
        }
      }
    }
  });

  test('the last chapter before Shavuot is the sixth', () {
    // Shabbat 29 Iyar 5786.
    expect(on(DateTime(2026, 5, 16)), [6]);
    // 24 Nisan, the first Shabbat after Pesach.
    expect(on(DateTime(2026, 4, 11)), [1]);
    expect(on(DateTime(2026, 4, 4)), isEmpty);
  });

  test('in Israel the day after Pesach waits for the communities abroad', () {
    // 22 Nisan 5789 is a Shabbat.
    final day = DateTime(2029, 4, 7);
    expect(HebrewDate.fromGregorian(day).day, 22);
    expect(on(day), isEmpty);
    expect(on(day.add(const Duration(days: 7))), [1]);
  });

  test('Edot HaMizrach stop at Shavuot, unless chosen otherwise', () {
    expect(PirkeiAvotSchedule.customOf('edot_mizrach'), AvotSeason.untilShavuot);
    expect(PirkeiAvotSchedule.customOf('sfard'), AvotSeason.untilRoshHashana);
    final afterShavuot = DateTime(2026, 6, 6);
    expect(on(afterShavuot, season: AvotSeason.untilShavuot), isEmpty);
    expect(on(afterShavuot), isNotEmpty);
  });

  test('not on the ninth of Av in Ashkenaz; in Chabad as always', () {
    // 9 Av 5789, a Shabbat.
    final day = DateTime(2029, 7, 21);
    expect(HebrewDate.fromGregorian(day).day, 9);
    expect(on(day), isEmpty);
    expect(on(day, nusach: 'chabad'), [3]);
    expect(on(day.add(const Duration(days: 7))), [3]);
  });

  test('during the week it is the chapter of the coming Shabbat', () {
    for (var i = 0; i < 7; i++) {
      expect(on(DateTime(2026, 5, 10 + i)), [6]);
    }
    expect(on(DateTime(2026, 12, 24)), isEmpty);
  });
}
