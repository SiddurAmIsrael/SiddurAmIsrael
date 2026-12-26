import 'package:kosher_dart/kosher_dart.dart';

import 'package:siddur_am_israel_chai/domain/entities/city.dart';
import 'package:siddur_am_israel_chai/domain/entities/havdalah_time.dart';
import 'package:siddur_am_israel_chai/domain/entities/prayer_zmanim.dart';
import 'package:siddur_am_israel_chai/domain/entities/reminder.dart';
import 'package:siddur_am_israel_chai/domain/entities/yahrzeit.dart';
import 'package:siddur_am_israel_chai/domain/services/city_clock.dart';
import 'package:siddur_am_israel_chai/domain/services/havdalah_calculator.dart';
import 'package:siddur_am_israel_chai/domain/services/kiddush_levana_window.dart';
import 'package:siddur_am_israel_chai/domain/services/prayer_zmanim_service.dart';
import 'package:siddur_am_israel_chai/domain/services/yahrzeit_calendar.dart';

/// Decides when to remind. No reminder ever falls on Shabbat or Yom Tov, from
/// candle lighting until havdalah.
class ReminderPlanner {
  const ReminderPlanner({
    this.prayerZmanim = const PrayerZmanimService(),
    this.yahrzeitCalendar = const YahrzeitCalendar(),
  });

  final PrayerZmanimService prayerZmanim;
  final YahrzeitCalendar yahrzeitCalendar;

  /// iOS keeps at most 64 pending notifications.
  static const maxReminders = 60;
  static const _maxDays = 45;

  /// A yahrzeit comes once a year, so those of the whole year are planned ahead:
  /// the app may stay closed for months. These places are kept for them.
  static const _maxYahrzeits = 20;

  /// The coming reminders in order: the daily ones for as many days as fit, and
  /// the yahrzeits of the coming year.
  List<Reminder> plan({
    required City city,
    required DateTime now,
    required String nusach,
    required ReminderSettings settings,
    List<Yahrzeit> yahrzeits = const [],
  }) {
    if (settings.enabled.isEmpty) return const [];
    final lead = Duration(minutes: settings.leadMinutes);
    final levana = settings.enabled.contains(ReminderKind.kiddushLevana)
        ? _levanaNights(city, now, waitsSevenDays: nusach != 'ashkenaz')
        : const <Reminder>[];
    final remembered = settings.enabled.contains(ReminderKind.yahrzeit)
        ? _yahrzeits(city, now, lead, yahrzeits, nusach)
        : const <Reminder>[];

    final yearly = remembered.where((r) => r.at.isAfter(now)).toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    final kept = yearly.take(_maxYahrzeits).toList();
    final room = maxReminders - kept.length;

    final result = <Reminder>[];
    for (var i = 0; i < _maxDays && result.length < room; i++) {
      final day = _Day(city, _shift(now, i), prayerZmanim);
      final reminders = [
        for (final kind in settings.enabled)
          if (_ofDay(kind, day, lead) case final reminder?) reminder,
        ...levana.where((r) => _isSameDay(r.at, day.date)),
      ]..sort((a, b) => a.at.compareTo(b.at));
      result.addAll(
        reminders.where((r) => r.at.isAfter(now) && !day.isHolyAt(r.at)),
      );
    }
    return [...result.take(room), ...kept]
      ..sort((a, b) => a.at.compareTo(b.at));
  }

  Reminder? _ofDay(ReminderKind kind, _Day day, Duration lead) {
    Reminder? before(DateTime? deadline, {DateTime? noLaterThan}) {
      if (deadline == null) return null;
      final latest = noLaterThan != null && noLaterThan.isBefore(deadline)
          ? noLaterThan
          : deadline;
      return Reminder(kind, latest.subtract(lead), deadline: deadline);
    }

    return switch (kind) {
      ReminderKind.sofZmanShma => before(day.zmanim.sofZmanShmaGra),
      // Before Shabbat the reminder must come ahead of candle lighting.
      ReminderKind.mincha =>
        before(day.zmanim.sunset, noLaterThan: day.candleLighting),
      ReminderKind.candleLighting => before(day.candleLighting),
      ReminderKind.sefiratHaomer => _omer(day, lead),
      ReminderKind.kiddushLevana => null, // planned by the month
      ReminderKind.yahrzeit => null, // planned by the year
    };
  }

  /// The count of the night that follows [day]. The number itself is never
  /// written: reading it aloud before the blessing would already count
  /// (שו״ע או״ח תפ״ט ד׳).
  Reminder? _omer(_Day day, Duration lead) {
    if (day.next.getDayOfOmer() <= 0) return null;
    final (at, isSpecial) = switch ((day.isHoly, day.isNextHoly)) {
      (false, false) => (day.zmanim.tzeit, false),
      (true, false) => (day.havdalah, false),
      (false, true) => (day.candleLighting?.subtract(lead), true),
      (true, true) => (null, false),
    };
    return at == null
        ? null
        : Reminder(ReminderKind.sefiratHaomer, at, isSpecial: isSpecial);
  }

  /// On the eve, in time to light the candle. When the eve is itself Shabbat or
  /// Yom Tov: once it is over, or, if another holy day follows, before it began.
  List<Reminder> _yahrzeits(City city, DateTime now, Duration lead,
      List<Yahrzeit> all, String nusach) {
    final result = <Reminder>[];
    for (final y in all) {
      final day = yahrzeitCalendar.next(y, _shift(now, 1), nusach: nusach);
      var eve = _Day(city, _shift(day, -1), prayerZmanim);
      if (eve.isHoly && !eve.isNextHoly) {
        final end = eve.havdalah;
        if (end != null) {
          result.add(Reminder(ReminderKind.yahrzeit, end,
              isSpecial: true, name: y.name));
        }
        continue;
      }
      while (eve.isHoly) {
        eve = _Day(city, _shift(eve.date, -1), prayerZmanim);
      }
      final deadline = eve.candleLighting ?? eve.zmanim.sunset;
      if (deadline != null) {
        result.add(Reminder(ReminderKind.yahrzeit, deadline.subtract(lead),
            deadline: deadline, name: y.name));
      }
    }
    return result;
  }

  /// The best night and the last night of each month.
  List<Reminder> _levanaNights(
    City city,
    DateTime now, {
    required bool waitsSevenDays,
  }) {
    final result = <Reminder>[];
    final today = JewishDate.fromDateTime(_shift(now, 0));
    var year = today.getJewishYear();
    var month = today.getJewishMonth();
    for (var i = 0; i < 3; i++) {
      final window = KiddushLevanaWindow.of(year, month,
          waitsSevenDays: waitsSevenDays);
      final nights = <_Day>[
        for (var d = _shift(city.local(window.start), 0);
            !d.isAfter(_shift(city.local(window.end), 0));
            d = _shift(d, 1))
          _Day(city, d, prayerZmanim),
      ].where((n) {
        final at = n.havdalah;
        return at != null &&
            window.contains(at) &&
            !n.isNextHoly &&
            _isAfterMourning(n.next);
      }).toList();

      if (nights.isNotEmpty) {
        // Motzaei Shabbat is preferred within the first ten days
        // (שו״ע או״ח תכ״ו ב׳ and Rema).
        final first = nights.firstWhere(
          (n) =>
              n.date.weekday == DateTime.saturday &&
              n.next.getJewishDayOfMonth() <= 10,
          orElse: () => nights.first,
        );
        for (final night in {first, nights.last}) {
          result.add(Reminder(
            ReminderKind.kiddushLevana,
            night.havdalah!,
            isSpecial: night == nights.last,
          ));
        }
      }
      (year, month) = _nextMonth(year, month);
    }
    return result;
  }

  /// In Av it waits until after Tisha B'Av, and in Tishrei until after Yom
  /// Kippur (Rema 426:2).
  static bool _isAfterMourning(JewishCalendar night) {
    final day = night.getJewishDayOfMonth();
    return switch (night.getJewishMonth()) {
      // When 9 Av is Shabbat, the fast is on Sunday the 10th.
      JewishDate.AV => day > 10 || (day == 10 && night.getDayOfWeek() != 1),
      JewishDate.TISHREI => day > 10,
      _ => true,
    };
  }

  static (int, int) _nextMonth(int year, int month) {
    final date = JewishDate.initDate(
      jewishYear: year,
      jewishMonth: month,
      jewishDayOfMonth: 15,
    );
    final next = JewishDate.fromDateTime(
        date.getGregorianCalendar().add(const Duration(days: 30)));
    return (next.getJewishYear(), next.getJewishMonth());
  }

  static DateTime _shift(DateTime d, int days) =>
      DateTime(d.year, d.month, d.day + days, 12);

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

/// A civil day at a place, with the night that follows it.
class _Day {
  _Day(this.city, this.date, PrayerZmanimService prayerZmanim)
      : zmanim = prayerZmanim.compute(city: city, date: date),
        _today = _calendar(date, city),
        next = _calendar(
            DateTime(date.year, date.month, date.day + 1, 12), city),
        _sun = ComplexZmanimCalendar.intGeoLocation(GeoLocation.setLocation(
            city.name, city.latitude, city.longitude, date))
          ..setCandleLightingOffset(city.candleLightingMinutes.toDouble());

  static JewishCalendar _calendar(DateTime date, City city) =>
      JewishCalendar.fromDateTime(date)..inIsrael = city.inIsrael;

  final City city;
  final DateTime date;
  final PrayerZmanim zmanim;
  final JewishCalendar _today;
  final JewishCalendar next;
  final ComplexZmanimCalendar _sun;

  late final bool isHoly = _today.isAssurBemelacha();
  late final bool isNextHoly = next.isAssurBemelacha();

  /// Before Shabbat or Yom Tov; null when today is itself holy, as candles
  /// are then not lit before sunset.
  late final DateTime? candleLighting =
      isNextHoly && !isHoly ? _here(_sun.getCandleLighting()) : null;

  /// When Shabbat or Yom Tov ends by the user's custom; on other days, the
  /// stricter nightfall.
  late final DateTime? havdalah = _here(
      (isHoly ? city.havdalah : HavdalahTime.degrees8Point5)
          .on(_sun, inIsrael: city.inIsrael));

  DateTime? _here(DateTime? t) => t == null ? null : city.local(t);

  bool isHolyAt(DateTime time) {
    if (isHoly) {
      final end = havdalah;
      return isNextHoly || end == null || time.isBefore(end);
    }
    final lighting = candleLighting;
    return lighting != null && !time.isBefore(lighting);
  }
}
