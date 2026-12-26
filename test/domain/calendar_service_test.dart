import 'package:flutter_test/flutter_test.dart';

import 'package:siddur_am_israel_chai/core/data/cities.dart';
import 'package:siddur_am_israel_chai/domain/entities/calendar_day.dart';
import 'package:siddur_am_israel_chai/domain/entities/city.dart';
import 'package:siddur_am_israel_chai/domain/entities/havdalah_time.dart';
import 'package:siddur_am_israel_chai/domain/services/calendar_service.dart';

void main() {
  const svc = CalendarService();
  final jerusalem = cityById('jerusalem');

  group('CalendarService', () {
    test('builds a day with the core zmanim populated (Jerusalem)', () {
      final day = svc.dayFor(DateTime(2025, 1, 15), jerusalem); // Wednesday

      expect(day.hebrewDateLabel, isNotEmpty);
      expect(day.dayOfWeekLabel, isNotEmpty);
      expect(day.gregorianLabel, '15 בינואר 2025');
      expect(day.zmanim.length, greaterThanOrEqualTo(14));

      bool present(String label) =>
          day.zmanim.any((z) => z.label == label && z.time != null);
      expect(present('הנץ החמה'), isTrue);
      expect(present('חצות היום'), isTrue);
      expect(present('שקיעת החמה'), isTrue);
    });

    test('exposes both מג״א and גר״א for סוף זמן ק״ש', () {
      final day = svc.dayFor(DateTime(2025, 1, 15), jerusalem);
      final shma = day.zmanim.where((z) => z.label == 'סוף זמן ק״ש').toList();
      expect(shma.length, 2);
      expect(shma.map((z) => z.note), containsAll(['מג״א', 'גר״א']));
    });

    test('tzeit is 18 minutes after sunset, but havdalah is later', () {
      final day = svc.dayFor(DateTime(2025, 1, 18), jerusalem); // Shabbat
      final sunset =
          day.zmanim.firstWhere((z) => z.label == 'שקיעת החמה').time!;
      final tzeit =
          day.zmanim.firstWhere((z) => z.label == 'צאת הכוכבים').time!;
      expect(tzeit.difference(sunset), const Duration(minutes: 18));
      for (final z in day.shabbatZmanim.where((z) => z.label == 'הבדלה')) {
        expect(z.time!.difference(sunset).inMinutes, greaterThan(30));
      }
    });

    test('a regular weekday has no candle-lighting / havdalah rows', () {
      final day = svc.dayFor(DateTime(2025, 1, 15), jerusalem); // Wednesday
      expect(day.shabbatZmanim, isEmpty);
    });

    group('Shabbat and Yom Tov times', () {
      final newYork = cityById('new_york');

      List<String> rows(DateTime date, [City? city]) => [
            for (final z in svc.dayFor(date, city ?? jerusalem).shabbatZmanim)
              '${z.label} ${z.note}',
          ];

      const before = 'הדלקת נרות 40 ד׳';
      const afterNightfall = 'הדלקת נרות אחרי צאת הכוכבים';
      const havdalah = ['הבדלה 8.5°', 'הבדלה רבינו תם'];

      test('none on Chol HaMoed, Chanukah, Purim and other weekdays', () {
        for (final date in [
          DateTime(2026, 9, 29), // Chol HaMoed Sukkot
          DateTime(2026, 12, 8), // Chanukah
          DateTime(2027, 3, 23), // Purim
          DateTime(2027, 4, 26), // Chol HaMoed Pesach
          DateTime(2027, 5, 25), // Lag BaOmer
          DateTime(2027, 8, 18), // Tu BeAv
        ]) {
          expect(rows(date), isEmpty, reason: '$date');
        }
      });

      test('a Friday has candle lighting only, even as Yom Tov', () {
        for (final date in [
          DateTime(2026, 10, 2), // Hoshana Rabbah
          DateTime(2026, 12, 11), // Chanukah
          DateTime(2027, 6, 11), // Shavuot
        ]) {
          expect(rows(date), [before], reason: '$date');
        }
      });

      test('Yom Tov that ends has havdalah', () {
        expect(rows(DateTime(2026, 9, 13)), havdalah); // Rosh Hashanah
        expect(rows(DateTime(2026, 9, 21)), havdalah); // Yom Kippur
        expect(rows(DateTime(2027, 4, 28)), havdalah); // last day of Pesach
      });

      test('for Yom Tov after Yom Tov candles wait for nightfall', () {
        expect(rows(DateTime(2026, 9, 12)), [afterNightfall]);
        expect(rows(DateTime(2027, 4, 22), newYork), [afterNightfall]);
        expect(rows(DateTime(2027, 4, 22)), havdalah);
      });

      test('for Yom Tov after Shabbat candles wait for nightfall', () {
        final eve = DateTime(2025, 4, 12); // Shabbat, erev Pesach
        final day = svc.dayFor(eve, jerusalem);
        final sunset =
            day.zmanim.firstWhere((z) => z.label == 'שקיעת החמה').time!;
        expect(rows(eve), [afterNightfall]);
        expect(day.shabbatZmanim.single.time!.isAfter(sunset), isTrue);
      });

      test('havdalah is rounded up to the whole minute', () {
        for (var i = 0; i < 52; i++) {
          final day = svc.dayFor(DateTime(2027, 1, 2 + 7 * i), jerusalem);
          for (final z in day.shabbatZmanim) {
            expect(z.time!.second, 0);
          }
        }
      });
    });

    test('Friday shows candle lighting', () {
      final day = svc.dayFor(DateTime(2025, 1, 17), jerusalem); // Friday
      expect(day.gregorian.weekday, DateTime.friday);
      expect(day.shabbatZmanim.any((z) => z.label == 'הדלקת נרות'), isTrue);
    });

    test('Shabbat shows havdalah for two opinions, incl. Rabbeinu Tam', () {
      final day = svc.dayFor(DateTime(2025, 1, 18), jerusalem); // Saturday
      expect(day.isShabbat, isTrue);
      final havdalah =
          day.shabbatZmanim.where((z) => z.label == 'הבדלה').toList();
      expect(havdalah.length, 2);
      expect(havdalah.any((z) => z.note == 'רבינו תם'), isTrue);
    });

    test('candle-lighting offset: 40 min Jerusalem, 20 min elsewhere', () {
      expect(jerusalem.candleLightingMinutes, 40);
      expect(cityById('tel_aviv').candleLightingMinutes, 20);

      final fri = svc.dayFor(DateTime(2025, 1, 17), jerusalem);
      final candle =
          fri.shabbatZmanim.firstWhere((z) => z.label == 'הדלקת נרות');
      expect(candle.note, contains('40'));
    });

    test("the user's customs set candle lighting and havdalah", () {
      final city = jerusalem.withCustoms(
          candleMinutes: 30, havdalah: HavdalahTime.minutes42);
      final friday = svc.dayFor(DateTime(2025, 1, 17), city);
      DateTime sunset(CalendarDay day) =>
          day.zmanim.firstWhere((z) => z.label == 'שקיעת החמה').time!;
      final candles = friday.shabbatZmanim.single;
      expect(sunset(friday).difference(candles.time!),
          const Duration(minutes: 30));

      final shabbat = svc.dayFor(DateTime(2025, 1, 18), city);
      expect([
        for (final z in shabbat.shabbatZmanim)
          (z.note, z.time!.difference(sunset(shabbat)).inMinutes),
      ], [
        ('42 ד׳', 42),
        ('רבינו תם', 72),
      ]);
    });

    test('with the custom of Rabbeinu Tam there is one havdalah', () {
      final city = jerusalem.withCustoms(havdalah: HavdalahTime.minutes72);
      final shabbat = svc.dayFor(DateTime(2025, 1, 18), city);
      expect(shabbat.shabbatZmanim.single.note, 'רבינו תם');
      expect(city.candleLightingMinutes, 40);
    });

    group('outside Eretz Yisrael', () {
      final summer = DateTime(2027, 6, 19); // Shabbat
      final winter = DateTime(2026, 12, 19); // Shabbat

      DateTime time(CalendarDay day, String label) =>
          day.zmanim.firstWhere((z) => z.label == label).time!;

      List<(String?, int)> havdalah(String id, HavdalahTime custom, DateTime d) {
        final day = svc.dayFor(d, cityById(id).withCustoms(havdalah: custom));
        return [
          for (final z in day.shabbatZmanim)
            (z.note, z.time!.difference(time(day, 'שקיעת החמה')).inMinutes),
        ];
      }

      test('minutes never come before the stricter nightfall', () {
        for (final id in ['new_york', 'paris', 'london']) {
          for (final date in [summer, winter]) {
            final [(_, stars), _] =
                havdalah(id, HavdalahTime.degrees8Point5, date);
            for (final custom in HavdalahTime.values) {
              for (final (_, minutes) in havdalah(id, custom, date)) {
                expect(minutes, greaterThanOrEqualTo(stars),
                    reason: '$id $date ${custom.name}');
              }
            }
          }
        }
      });

      test('a London summer: 8.5° is later even than 72 minutes', () {
        final [custom, tam] = havdalah('london', HavdalahTime.minutes42, summer);
        expect(custom.$1, '8.5°');
        expect(custom.$2, inInclusiveRange(73, 77));
        expect(tam, ('רבינו תם', custom.$2));
      });

      test('minutes that are late enough stay as chosen', () {
        expect(havdalah('new_york', HavdalahTime.minutes50, winter),
            [('50 ד׳', 50), ('רבינו תם', 72)]);
      });

      test('in Israel the chosen minutes are kept', () {
        expect(havdalah('jerusalem', HavdalahTime.minutes42, summer).first,
            ('42 ד׳', 42));
      });

      test('weekday nightfall waits for three medium stars', () {
        final day = svc.dayFor(summer, cityById('london'));
        final tzeit = day.zmanim.firstWhere((z) => z.label == 'צאת הכוכבים');
        expect(tzeit.note, '7.08°');
        expect(tzeit.time!.difference(time(day, 'שקיעת החמה')).inMinutes,
            inInclusiveRange(57, 61));
      });
    });

    test('cityById falls back to Jerusalem for an unknown id', () {
      expect(cityById('nope').id, 'jerusalem');
    });

    test('extra info includes Daf Yomi (modern date)', () {
      final day = svc.dayFor(DateTime(2025, 1, 15), jerusalem);
      expect(day.extraInfo.any((r) => r.label == 'דף יומי'), isTrue);
    });

    test('upcoming events: present, distinct, ordered by days-until', () {
      final day = svc.dayFor(DateTime(2025, 1, 15), jerusalem);
      expect(day.upcoming, isNotEmpty);
      expect(day.upcoming.length, lessThanOrEqualTo(5));
      for (var i = 1; i < day.upcoming.length; i++) {
        expect(day.upcoming[i].daysUntil,
            greaterThanOrEqualTo(day.upcoming[i - 1].daysUntil));
      }
      final names = day.upcoming.map((e) => e.name).toSet();
      expect(names.length, day.upcoming.length); // distinct labels
    });

    test('molad is announced on a Shabbat Mevarchim (within ~5 weeks)', () {
      // Every Hebrew month has a Shabbat Mevarchim, so a 40-day scan must hit one.
      var found = false;
      final start = DateTime(2025, 1, 1);
      for (var i = 0; i < 40; i++) {
        final day = svc.dayFor(start.add(Duration(days: i)), jerusalem);
        if (day.extraInfo.any((r) => r.label.startsWith('מולד'))) {
          found = true;
          break;
        }
      }
      expect(found, isTrue);
    });

    group('upcoming pinned to upcomingBase', () {
      final today = DateTime(2025, 1, 15);

      test('browsing a different day keeps the upcoming list of today', () {
        final pinnedFromToday = svc.dayFor(today, jerusalem).upcoming;
        final browsedFarAway = svc
            .dayFor(DateTime(2025, 3, 2), jerusalem, upcomingBase: today)
            .upcoming;

        expect(
          browsedFarAway.map((e) => '${e.name}|${e.hebrewDate}|${e.daysUntil}'),
          pinnedFromToday.map((e) => '${e.name}|${e.hebrewDate}|${e.daysUntil}'),
        );
      });

      test('days-until is measured from the base, not the browsed day', () {
        final browsed = svc
            .dayFor(DateTime(2025, 6, 20), jerusalem, upcomingBase: today)
            .upcoming;
        final direct = svc.dayFor(today, jerusalem).upcoming;
        expect(browsed.first.daysUntil, direct.first.daysUntil);
      });

      test('without upcomingBase the browsed day remains the reference', () {
        final a = svc.dayFor(today, jerusalem).upcoming;
        final b = svc.dayFor(DateTime(2025, 3, 2), jerusalem).upcoming;
        expect(a.map((e) => e.name), isNot(equals(b.map((e) => e.name))));
      });
    });
  });
}
