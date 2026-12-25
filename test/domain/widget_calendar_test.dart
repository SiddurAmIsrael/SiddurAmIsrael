import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/core/data/cities.dart';
import 'package:siddur_am_israel_chai/domain/entities/havdalah_time.dart';
import 'package:siddur_am_israel_chai/domain/entities/user_context.dart';
import 'package:siddur_am_israel_chai/domain/entities/widget_content.dart';
import 'package:siddur_am_israel_chai/domain/services/widget_calendar.dart';

void main() {
  final calendar = WidgetCalendar();
  final jerusalem = cityById('jerusalem');
  const user = UserContext(nusach: 'ashkenaz');

  String times(List<WidgetZman> all) => [
        for (final z in all)
          '${z.label} ${z.time.hour}:${z.time.minute.toString().padLeft(2, '0')}',
      ].join(', ');

  WidgetHolyDay next(DateTime now, {String city = 'jerusalem'}) =>
      calendar.holyDaysFrom(now, cityById(city)).first;

  group('Shabbat and Yom Tov', () {
    test('an ordinary Shabbat', () {
      final shabbat = next(DateTime(2026, 12, 23, 9));
      expect(shabbat.title, 'שבת ויחי');
      expect(shabbat.date, 'ט״ז בטבת');
      expect(times(shabbat.main), 'הדלקת נרות 16:01, צאת השבת 17:21');
      expect(
        times(shabbat.times),
        'הדלקת נרות 16:01, שקיעת החמה 16:41, צאת השבת 17:21, רבנו תם 17:54',
      );
    });

    test('stays until it is over, and then the next one comes', () {
      expect(next(DateTime(2026, 12, 26, 17)).title, 'שבת ויחי');
      expect(next(DateTime(2026, 12, 26, 18)).title, 'שבת שמות');
    });

    test('follows the custom of the user', () {
      final city = jerusalem.withCustoms(
          candleMinutes: 30, havdalah: HavdalahTime.minutes72);
      final shabbat =
          calendar.holyDaysFrom(DateTime(2026, 12, 23), city).first;
      expect(times(shabbat.times),
          'הדלקת נרות 16:11, שקיעת החמה 16:41, צאת השבת 17:54');
    });

    test('Yom Tov next to Shabbat is one, with candles for Shabbat', () {
      final shavuot = next(DateTime(2027, 6, 9, 9));
      expect(shavuot.title, 'שבועות ושבת');
      expect(shavuot.main.map((z) => z.label),
          ['הדלקת נרות (ה׳)', 'צאת השבת (שבת)']);
      expect(shavuot.times[1].label, 'הדלקת נרות (ו׳)');
      expect(shavuot.times[1].time.day, 11);
    });

    test('names the festivals', () {
      expect(next(DateTime(2026, 9, 11, 9)).title, 'ראש השנה');
      expect(next(DateTime(2026, 9, 20, 9)).title, 'יום כיפור');
      expect(next(DateTime(2026, 9, 20, 9)).main.last.label, 'צאת הצום');
      expect(next(DateTime(2027, 4, 23, 9)).title, 'שבת חול המועד');
      expect(next(DateTime(2027, 4, 27, 9)).title, 'שביעי של פסח');
      expect(next(DateTime(2026, 9, 25, 9), city: 'new_york').main, hasLength(2));
    });
  });

  group('the Hebrew day', () {
    WidgetDay on(DateTime now) =>
        calendar.daysFrom(now, jerusalem, user).first;

    test('Rosh Chodesh names what is added', () {
      final day = on(DateTime(2027, 2, 8, 9));
      expect(day.weekday, 'יום שני');
      expect(day.date, 'א׳ באדר');
      expect(day.parsha, 'פרשת תרומה');
      expect(day.special, 'ראש חודש');
      expect(day.changes, ['אין תחנון', 'יעלה ויבוא', 'חצי הלל', 'מוסף']);
    });

    test('changes at nightfall', () {
      expect(on(DateTime(2026, 12, 23, 17)).date, 'י״ג בטבת');
      expect(on(DateTime(2026, 12, 23, 17, 30)).date, 'י״ד בטבת');
    });

    test('an ordinary day has only the parsha', () {
      final day = on(DateTime(2026, 12, 23, 9));
      expect(day.special, isNull);
      expect(day.changes, isEmpty);
      expect(day.parsha, 'פרשת ויחי');
    });

    test('the first day of Tal Umatar is announced once', () {
      // 7 Cheshvan 5787 is Sunday, 18 October 2026.
      expect(on(DateTime(2026, 10, 18, 9)).changes, ['מתחילים ״ותן טל ומטר״']);
      expect(on(DateTime(2026, 10, 19, 9)).changes, isEmpty);
      // Abroad it falls on Shabbat, 5 December 2026: from the night after it.
      final abroad = calendar.daysFrom(DateTime(2026, 12, 4, 12),
          cityById('london'), user.copyWith(isInIsrael: false));
      expect([
        for (final d in abroad)
          if (d.changes.contains('מתחילים ״ותן טל ומטר״')) d.weekday,
      ], ['יום ראשון']);
    });

    test('there are two weeks, in order', () {
      final all = calendar.daysFrom(DateTime(2026, 12, 23, 9), jerusalem, user);
      expect(all.length, greaterThanOrEqualTo(14));
      for (var i = 1; i < all.length; i++) {
        expect(all[i].start.isAfter(all[i - 1].start), isTrue);
      }
    });
  });
}
