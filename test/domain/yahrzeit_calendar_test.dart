import 'package:flutter_test/flutter_test.dart';

import 'package:siddur_am_israel_chai/core/calendar/hebrew_date.dart';
import 'package:siddur_am_israel_chai/core/data/cities.dart';
import 'package:siddur_am_israel_chai/domain/entities/reminder.dart';
import 'package:siddur_am_israel_chai/domain/entities/yahrzeit.dart';
import 'package:siddur_am_israel_chai/domain/services/reminder_planner.dart';
import 'package:siddur_am_israel_chai/domain/services/yahrzeit_calendar.dart';

void main() {
  const calendar = YahrzeitCalendar();

  Yahrzeit died(int day, int month, int year, {AdarCustom? adar}) => Yahrzeit(
        name: 'משה בן שרה',
        year: year,
        month: month,
        day: day,
        adar: adar,
      );

  /// (day, month) of each yahrzeit in [year].
  List<(int, int)> inYear(Yahrzeit y, int year, [String nusach = 'ashkenaz']) =>
      [
        for (final d in calendar.inYear(y, year, nusach: nusach))
          (HebrewDate.fromGregorian(d).day, HebrewDate.fromGregorian(d).month),
      ];

  test('the same Hebrew date every year, from the year after', () {
    final y = died(14, HebrewDate.tevet, 5780);
    expect(inYear(y, 5780), isEmpty);
    for (var year = 5781; year < 5790; year++) {
      expect(inYear(y, year), [(14, HebrewDate.tevet)]);
    }
  });

  group('Adar of an ordinary year, in a leap year', () {
    final y = died(7, HebrewDate.adar, 5783);
    const first = (7, HebrewDate.adarI);
    const second = (7, HebrewDate.adarII);

    test('by the custom of the nusach', () {
      expect(inYear(y, 5784), [first]);
      expect(inYear(y, 5784, 'sfard'), [first]);
      expect(inYear(y, 5784, 'edot_mizrach'), [second]);
      expect(inYear(y, 5784, 'chabad'), [first, second]);
    });

    test('or by the choice of the user', () {
      final chosen = died(7, HebrewDate.adar, 5783, adar: AdarCustom.second);
      expect(inYear(chosen, 5784), [second]);
      expect(inYear(chosen, 5784, 'chabad'), [second]);
    });

    test('once in an ordinary year, whatever the custom', () {
      expect(inYear(y, 5785, 'chabad'), [(7, HebrewDate.adar)]);
    });
  });

  test('one who died in a leap year is remembered in the same Adar', () {
    for (final nusach in ['ashkenaz', 'edot_mizrach', 'chabad']) {
      expect(inYear(died(7, HebrewDate.adarI, 5784), 5787, nusach),
          [(7, HebrewDate.adarI)]);
      expect(inYear(died(7, HebrewDate.adarII, 5784), 5787, nusach),
          [(7, HebrewDate.adarII)]);
    }
  });

  test('the 30th of a month that is short that year', () {
    var checked = 0;
    for (var year = 5770; year < 5786; year++) {
      if (HebrewDate.daysInMonth(HebrewDate.kislev, year) < 30) continue;
      final y = died(30, HebrewDate.kislev, year);
      for (var later = year + 1; later < year + 6; later++) {
        if (HebrewDate.daysInMonth(HebrewDate.kislev, later) == 30) {
          expect(inYear(y, later), [(30, HebrewDate.kislev)]);
          continue;
        }
        checked++;
        final hadFirst =
            HebrewDate.daysInMonth(HebrewDate.kislev, year + 1) == 30;
        expect(inYear(y, later),
            [hadFirst ? (1, HebrewDate.tevet) : (29, HebrewDate.kislev)]);
        expect(inYear(y, later, 'edot_mizrach'), [(1, HebrewDate.tevet)]);
      }
    }
    expect(checked, greaterThan(5));
  });

  test('the next one, today included', () {
    final y = died(14, HebrewDate.tevet, 5780);
    final day = DateTime(2026, 12, 24, 12); // 14 Tevet 5787
    expect(calendar.next(y, DateTime(2026, 12, 24, 8), nusach: 'sfard'), day);
    final after = calendar.next(y, DateTime(2026, 12, 25), nusach: 'sfard');
    expect(HebrewDate.fromGregorian(after).year, 5788);
    expect(calendar.on(day, [y], nusach: 'sfard'), [y]);
    expect(calendar.on(DateTime(2026, 12, 25), [y], nusach: 'sfard'), isEmpty);
  });

  group('the reminder', () {
    Reminder reminder(DateTime yahrzeit, {String city = 'jerusalem'}) {
      final h = HebrewDate.fromGregorian(yahrzeit);
      return const ReminderPlanner().plan(
        city: cityById(city),
        now: yahrzeit.subtract(const Duration(days: 10)),
        nusach: 'ashkenaz',
        settings: const ReminderSettings(enabled: {ReminderKind.yahrzeit}),
        yahrzeits: [died(h.day, h.month, h.year - 3)],
      ).single;
    }

    test('comes on the eve, before sunset', () {
      final r = reminder(DateTime(2027, 1, 13, 12)); // Wednesday
      expect((r.at.month, r.at.day, r.at.hour), (1, 12, 16));
      expect(r.deadline!.difference(r.at), const Duration(minutes: 30));
      expect(r.name, 'משה בן שרה');
    });

    test('for Shabbat, before the candles of Shabbat', () {
      final r = reminder(DateTime(2027, 1, 16, 12));
      expect((r.at.day, r.at.hour), (15, 15));
      expect(r.isSpecial, isFalse);
    });

    test('for Sunday, once Shabbat is over', () {
      final r = reminder(DateTime(2027, 1, 17, 12));
      expect((r.at.day, r.at.hour, r.isSpecial), (16, 17, true));
    });

    test('for the second day of Yom Tov, before the first began', () {
      // Rosh Hashanah 5788 is Shabbat and Sunday.
      final r = reminder(DateTime(2027, 10, 3, 12));
      expect((r.at.month, r.at.day), (10, 1));
    });

    test('is planned for the whole coming year, beside the daily ones', () {
      final now = DateTime(2026, 12, 27, 9);
      final all = [
        for (final month in [HebrewDate.adar, HebrewDate.sivan, HebrewDate.elul])
          died(12, month, 5780),
      ];
      final plan = const ReminderPlanner().plan(
        city: cityById('jerusalem'),
        now: now,
        nusach: 'ashkenaz',
        settings: ReminderSettings(enabled: ReminderKind.values.toSet()),
        yahrzeits: all,
      );
      expect(plan.length, ReminderPlanner.maxReminders);
      final yearly = plan.where((r) => r.kind == ReminderKind.yahrzeit);
      expect(yearly.length, 3);
      expect(yearly.last.at.difference(now).inDays, greaterThan(200));
      for (var i = 1; i < plan.length; i++) {
        expect(plan[i].at.isBefore(plan[i - 1].at), isFalse);
      }
    });

    test('leaves room for the daily ones when there are many', () {
      final plan = const ReminderPlanner().plan(
        city: cityById('jerusalem'),
        now: DateTime(2026, 12, 27, 9),
        nusach: 'ashkenaz',
        settings: const ReminderSettings(
            enabled: {ReminderKind.mincha, ReminderKind.yahrzeit}),
        yahrzeits: [
          for (var day = 1; day <= 29; day++) died(day, HebrewDate.sivan, 5780),
        ],
      );
      expect(plan.length, lessThanOrEqualTo(ReminderPlanner.maxReminders));
      expect(plan.where((r) => r.kind == ReminderKind.mincha).length,
          greaterThan(30));
    });
  });
}
