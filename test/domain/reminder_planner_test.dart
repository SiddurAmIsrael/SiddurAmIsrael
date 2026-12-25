import 'package:flutter_test/flutter_test.dart';
import 'package:kosher_dart/kosher_dart.dart';
import 'package:siddur_am_israel_chai/core/data/cities.dart';
import 'package:siddur_am_israel_chai/domain/entities/city.dart';
import 'package:siddur_am_israel_chai/domain/entities/havdalah_time.dart';
import 'package:siddur_am_israel_chai/domain/entities/reminder.dart';
import 'package:siddur_am_israel_chai/domain/services/kiddush_levana_window.dart';
import 'package:siddur_am_israel_chai/domain/services/reminder_planner.dart';

void main() {
  const planner = ReminderPlanner();
  final jerusalem = cityById('jerusalem');

  List<Reminder> plan(
    Set<ReminderKind> enabled,
    DateTime now, {
    City? city,
    String nusach = 'ashkenaz',
    int lead = 30,
  }) =>
      planner.plan(
        city: city ?? jerusalem,
        now: now,
        nusach: nusach,
        settings: ReminderSettings(enabled: enabled, leadMinutes: lead),
      );

  Iterable<Reminder> on(List<Reminder> all, int y, int m, int d) => all
      .where((r) => r.at.year == y && r.at.month == m && r.at.day == d);

  test('nothing is planned until something is turned on', () {
    expect(plan({}, DateTime(2026, 12, 24)), isEmpty);
  });

  test('Shema and Mincha come before their time, in order', () {
    final all = plan(
        {ReminderKind.mincha, ReminderKind.sofZmanShma}, DateTime(2026, 12, 23));
    final day = on(all, 2026, 12, 23).toList();
    expect(day.map((r) => r.kind),
        [ReminderKind.sofZmanShma, ReminderKind.mincha]);
    for (final r in day) {
      expect(r.deadline!.difference(r.at), const Duration(minutes: 30));
    }
  });

  test('what has passed is not planned', () {
    final all = plan({ReminderKind.sofZmanShma}, DateTime(2026, 12, 23, 14));
    expect(on(all, 2026, 12, 23), isEmpty);
    expect(on(all, 2026, 12, 24), hasLength(1));
  });

  test("reminders keep to the user's Shabbat times", () {
    final city = jerusalem.withCustoms(
        candleMinutes: 20, havdalah: HavdalahTime.minutes72);
    DateTime at(ReminderKind kind, DateTime now, City city) =>
        plan({kind}, now, city: city).first.at;

    final friday = DateTime(2026, 12, 25, 8);
    expect(
      at(ReminderKind.candleLighting, friday, city)
          .difference(at(ReminderKind.candleLighting, friday, jerusalem)),
      const Duration(minutes: 20),
    );

    // The Omer on Motzaei Shabbat waits for the end of Shabbat.
    final shabbat = DateTime(2027, 5, 1, 8);
    expect(
      at(ReminderKind.sefiratHaomer, shabbat, city)
          .isAfter(at(ReminderKind.sefiratHaomer, shabbat, jerusalem)),
      isTrue,
    );
  });

  test('on Friday Mincha comes ahead of candle lighting', () {
    final friday = on(
      plan({ReminderKind.mincha, ReminderKind.candleLighting},
          DateTime(2026, 12, 25)),
      2026,
      12,
      25,
    ).toList();
    final candles =
        friday.singleWhere((r) => r.kind == ReminderKind.candleLighting);
    final mincha = friday.singleWhere((r) => r.kind == ReminderKind.mincha);
    expect(mincha.at, candles.at);
    expect(mincha.deadline!.isAfter(candles.deadline!), isTrue);
  });

  test('never on Shabbat or Yom Tov, in Israel and abroad, all year', () {
    for (final city in [jerusalem, cityById('new_york')]) {
      for (var i = 0; i < 13; i++) {
        final all = plan(ReminderKind.values.toSet(), DateTime(2027, 1 + i),
            city: city);
        expect(all.length, lessThanOrEqualTo(ReminderPlanner.maxReminders));
        for (final r in all) {
          // Every reminder is at a place's evening or day; test by its date.
          final local = city.inIsrael
              ? r.at
              : r.at.toUtc().subtract(const Duration(hours: 5));
          final day = DateTime(local.year, local.month, local.day, 12);
          final jc = JewishCalendar.fromDateTime(day)
            ..inIsrael = city.inIsrael;
          if (!jc.isAssurBemelacha()) continue;
          // Allowed only after nightfall, for the night that follows.
          final sun = ComplexZmanimCalendar.intGeoLocation(
              GeoLocation.setLocation(
                  city.name, city.latitude, city.longitude, day));
          expect(r.at.isBefore(sun.getTzaisGeonim8Point5Degrees()!), isFalse,
              reason: '${city.id} ${r.kind} ${r.at}');
        }
      }
    }
  });

  group('Omer', () {
    // Pesach 5787: 15 Nisan is Thursday, 22 April 2027.
    final all = plan({ReminderKind.sefiratHaomer}, DateTime(2027, 4, 20));

    test('starts on the second night, after the first day of Pesach', () {
      expect(all.first.at.day, 22);
      expect(all.first.isSpecial, isFalse);
    });

    test('Friday is reminded before candle lighting', () {
      final friday = on(all, 2027, 4, 23).single;
      expect(friday.isSpecial, isTrue);
      expect(friday.at.hour, lessThan(19));
    });

    test('motzaei Shabbat waits for nightfall', () {
      expect(on(all, 2027, 4, 24).single.at.hour, greaterThanOrEqualTo(19));
    });

    test('is counted 49 nights', () {
      final later = plan({ReminderKind.sefiratHaomer}, DateTime(2027, 5, 20));
      final nights = {
        for (final r in [...all, ...later]) (r.at.month, r.at.day),
      };
      // The seventh day of Pesach runs from Tuesday night to Wednesday night;
      // no reminder is lost, as each eve is reminded in advance.
      expect(nights, hasLength(49));
    });
  });

  group('Kiddush Levana', () {
    test('the molad of Tevet 5787 is 9 December, 11:11 and 4 parts', () {
      expect(
        KiddushLevanaWindow.moladOf(5787, JewishDate.TEVES),
        DateTime.utc(2026, 12, 9, 8, 50, 17),
      );
    });

    test('is reminded on motzaei Shabbat and on the last night', () {
      final tevet = plan({ReminderKind.kiddushLevana}, DateTime(2026, 12, 10))
          .where((r) => r.at.month == 12)
          .toList();
      expect(tevet.map((r) => (r.at.day, r.isSpecial)),
          [(12, false), (23, true)]);
      expect(tevet.first.at.weekday, DateTime.saturday);
    });

    test('Sfard and Edot HaMizrach wait seven days', () {
      final tevet = plan({ReminderKind.kiddushLevana}, DateTime(2026, 12, 10),
              nusach: 'edot_mizrach')
          .first;
      expect(tevet.at.isBefore(DateTime(2026, 12, 16, 10)), isFalse);
    });

    test('in Tishrei only after Yom Kippur, in Av after Tisha B\'Av', () {
      // Yom Kippur 5788: 11 October 2027. Tisha B'Av 5787: 12 August 2027.
      final tishrei =
          plan({ReminderKind.kiddushLevana}, DateTime(2027, 10, 2)).first;
      expect((tishrei.at.month, tishrei.at.day), (10, 11));
      final av =
          plan({ReminderKind.kiddushLevana}, DateTime(2027, 8, 5)).first;
      expect((av.at.month, av.at.day), (8, 12));
    });

    test("when Tisha B'Av is put off to Sunday, only after the fast", () {
      // 9 Av 5782 was Shabbat, 6 August 2022; the fast ended on the 7th.
      final av = plan({ReminderKind.kiddushLevana}, DateTime(2022, 8, 1)).first;
      expect((av.at.month, av.at.day), (8, 7));
    });
  });
}
