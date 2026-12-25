import 'package:kosher_dart/kosher_dart.dart';

import 'package:siddur_am_israel_chai/core/calendar/hebrew_date.dart';
import 'package:siddur_am_israel_chai/core/utils/hebrew_formatter.dart';
import 'package:siddur_am_israel_chai/domain/entities/city.dart';
import 'package:siddur_am_israel_chai/domain/entities/day_flags.dart';
import 'package:siddur_am_israel_chai/domain/entities/havdalah_time.dart';
import 'package:siddur_am_israel_chai/domain/entities/user_context.dart';
import 'package:siddur_am_israel_chai/domain/entities/widget_content.dart';
import 'package:siddur_am_israel_chai/domain/services/halachic_calendar_service.dart';
import 'package:siddur_am_israel_chai/domain/services/havdalah_calculator.dart';
import 'package:siddur_am_israel_chai/domain/services/i_calendar_flag_provider.dart';

/// The coming days, Shabbatot and festivals, as the home-screen widgets show
/// them. In Hebrew, like the calendar of the app.
class WidgetCalendar {
  WidgetCalendar({ICalendarFlagProvider? flags})
      : _flags = flags ?? HalachicCalendarService();

  final ICalendarFlagProvider _flags;
  final _format = HebrewDateFormatter()..hebrewFormat = true;

  static const days = 14;

  /// The Hebrew days from the one at [now] on.
  List<WidgetDay> daysFrom(DateTime now, City city, UserContext user) {
    final result = <WidgetDay>[];
    var flagsBefore = _flags.flagsFor(_shift(now, -1), user);
    for (var i = 0; i <= days; i++) {
      final date = _shift(now, i);
      final flags = _flags.flagsFor(date, user);
      final start = HavdalahTime.degrees8Point5
          .on(_sun(_shift(date, -1), city), inIsrael: city.inIsrael);
      if (start != null) {
        result.add(_day(date, start, city, flags, flagsBefore));
      }
      // What begins on Shabbat is first said on the night after it.
      if (date.weekday != DateTime.saturday) flagsBefore = flags;
    }
    // The last one that has begun is today.
    final today = result.lastIndexWhere((d) => !d.start.isAfter(now));
    return today < 0 ? result : result.sublist(today);
  }

  WidgetDay _day(DateTime date, DateTime start, City city, DayFlags flags,
      DayFlags before) {
    final hebrew = HebrewDate.fromGregorian(date);
    final jc = _calendar(date, city);
    final festival = _festivalName(jc) ?? _format.formatYomTov(jc);
    bool has(String flag) => flags.flags.contains(flag);
    bool begins(String flag) => has(flag) && !before.flags.contains(flag);
    final isHoly = jc.isAssurBemelacha();
    return WidgetDay(
      start: start,
      weekday: HebrewFormatter.dayOfWeekName(date.weekday),
      date: _dateOf(hebrew),
      year: HebrewFormatter.formatHebrewYear(hebrew.year),
      parsha: _parshaOfWeek(date, city),
      special: festival.isNotEmpty
          ? festival
          : jc.isRoshChodesh()
              ? 'ראש חודש'
              : null,
      changes: [
        // Its own prayers are not in the app.
        if (!isHoly) ...[
          if (flags.skipTachanun)
            'אין תחנון'
          else if (flags.skipTachanunMincha &&
              date.weekday != DateTime.friday)
            'אין תחנון במנחה',
          if (flags.sayYaalehVeyavo) 'יעלה ויבוא',
          if (flags.sayAlHaNisim) 'על הניסים',
          if (flags.isAsaretYemeiTeshuva) 'עשרת ימי תשובה',
          if (flags.isFastDay) 'עננו',
          if (has(DayFlag.fullHallel)) 'הלל שלם',
          if (has(DayFlag.halfHallel)) 'חצי הלל',
          if (has(DayFlag.musafDay)) 'מוסף',
        ],
        if (date.weekday != DateTime.saturday && begins(DayFlag.talUmatar))
          'מתחילים ״ותן טל ומטר״',
        if (flags.omerDay case final omer?)
          '${HebrewFormatter.toHebrewNumeral(omer)} בעומר',
      ],
    );
  }

  /// The Shabbatot and festivals that are not yet over at [now]. Days that
  /// follow each other without a break are one.
  List<WidgetHolyDay> holyDaysFrom(DateTime now, City city) {
    final result = <WidgetHolyDay>[];
    // Begin early enough not to cut into one that is already under way.
    var date = _shift(now, -3);
    final last = _shift(now, days + 7);
    while (!date.isAfter(last)) {
      if (!_calendar(date, city).isAssurBemelacha()) {
        date = _shift(date, 1);
        continue;
      }
      final span = <DateTime>[];
      while (_calendar(date, city).isAssurBemelacha()) {
        span.add(date);
        date = _shift(date, 1);
      }
      final holy = _holyDay(span, city);
      if (holy != null && holy.end.isAfter(now)) result.add(holy);
    }
    return result;
  }

  WidgetHolyDay? _holyDay(List<DateTime> span, City city) {
    final eve = _shift(span.first, -1);
    final eveSun = _sun(eve, city);
    final lastSun = _sun(span.last, city);
    final end = city.havdalah.on(lastSun, inIsrael: city.inIsrael);
    final candles = eveSun.getCandleLighting();
    if (end == null || candles == null) return null;

    // With more than one day the hour alone does not say when.
    final isLong = span.length > 1;
    String on(DateTime day) =>
        isLong ? ' (${_weekdayLetter(day.weekday)})' : '';

    final sunset = eveSun.getSunset();
    // Candles for Shabbat are lit before sunset also when Friday is Yom Tov.
    final friday = [
      for (final d in span.take(span.length - 1))
        if (d.weekday == DateTime.friday) d,
    ].firstOrNull;
    final fridayCandles =
        friday == null ? null : _sun(friday, city).getCandleLighting();
    final tam = city.havdalah == HavdalahTime.minutes72
        ? null
        : HavdalahTime.minutes72.on(lastSun, inIsrael: city.inIsrael);

    final lighting = WidgetZman('הדלקת נרות${on(eve)}', candles);
    final leaving = WidgetZman('${_endName(span.last, city)}${on(span.last)}', end);
    return WidgetHolyDay(
      title: _titleOf(span, city),
      date: _dateOf(HebrewDate.fromGregorian(span.first)),
      main: [lighting, leaving],
      times: [
        lighting,
        if (sunset != null && fridayCandles == null)
          WidgetZman('שקיעת החמה', sunset),
        if (fridayCandles != null)
          WidgetZman('הדלקת נרות (ו׳)', fridayCandles),
        leaving,
        if (tam != null) WidgetZman('רבנו תם', tam),
      ],
      end: tam != null && tam.isAfter(end) ? tam : end,
    );
  }

  String _endName(DateTime last, City city) {
    final jc = _calendar(last, city);
    if (jc.getYomTovIndex() == JewishCalendar.YOM_KIPPUR) return 'צאת הצום';
    return jc.isYomTovAssurBemelacha() ? 'צאת החג' : 'צאת השבת';
  }

  String _titleOf(List<DateTime> span, City city) {
    final names = <String>[];
    for (final day in span) {
      final jc = _calendar(day, city);
      var name = _festivalName(jc);
      if (name == null) {
        final parsha = _format.formatParsha(jc);
        name = span.length > 1
            ? 'שבת'
            : jc.isCholHamoed()
                ? 'שבת חול המועד'
                : parsha.isEmpty
                    ? 'שבת'
                    : 'שבת $parsha';
      }
      if (!names.contains(name)) names.add(name);
    }
    return names.join(' ו');
  }

  /// The Yom Tov on [jc], or null when work is permitted or it is only Shabbat.
  String? _festivalName(JewishCalendar jc) {
    if (!jc.isYomTovAssurBemelacha()) return null;
    final isEndOfPesach = jc.getYomTovIndex() == JewishCalendar.PESACH &&
        jc.getJewishDayOfMonth() > 20;
    return isEndOfPesach ? 'שביעי של פסח' : _format.formatYomTov(jc);
  }

  String? _parshaOfWeek(DateTime date, City city) {
    final shabbat = _shift(date, (DateTime.saturday - date.weekday) % 7);
    final parsha = _format.formatParsha(_calendar(shabbat, city));
    return parsha.isEmpty ? null : 'פרשת $parsha';
  }

  static String _dateOf(HebrewDate d) =>
      '${HebrewFormatter.toHebrewNumeral(d.day)} '
      'ב${HebrewFormatter.monthName(d.month)}';

  static String _weekdayLetter(int weekday) => weekday == DateTime.saturday
      ? 'שבת'
      : HebrewFormatter.toHebrewNumeral(weekday % 7 + 1);

  static JewishCalendar _calendar(DateTime date, City city) =>
      JewishCalendar.fromDateTime(date)..inIsrael = city.inIsrael;

  static ComplexZmanimCalendar _sun(DateTime date, City city) =>
      ComplexZmanimCalendar.intGeoLocation(GeoLocation.setLocation(
          city.name, city.latitude, city.longitude, date))
        ..setCandleLightingOffset(city.candleLightingMinutes.toDouble());

  static DateTime _shift(DateTime d, int days) =>
      DateTime(d.year, d.month, d.day + days, 12);
}
