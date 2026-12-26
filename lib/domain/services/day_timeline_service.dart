import 'package:kosher_dart/kosher_dart.dart';

import 'package:siddur_am_israel_chai/domain/entities/city.dart';
import 'package:siddur_am_israel_chai/domain/entities/day_timeline.dart';
import 'package:siddur_am_israel_chai/domain/services/city_clock.dart';
import 'package:siddur_am_israel_chai/domain/services/prayer_zmanim_service.dart';
import 'package:siddur_am_israel_chai/domain/services/service_time_resolver.dart';

/// Builds the day timeline shown on the prayers home screen.
///
/// Shitot match the rest of the siddur: alot is 72 minutes before sunrise, and
/// sof zman Shema/Tefila (GRA) and tzeit come from [PrayerZmanimService], so
/// the timeline always agrees with the time notes inside the prayers.
class DayTimelineService {
  const DayTimelineService({
    this.prayerZmanim = const PrayerZmanimService(),
  });

  final PrayerZmanimService prayerZmanim;

  DayTimeline build({
    required City city,
    required DateTime now,
    required PrayerService current,
  }) {
    // Maariv after midnight belongs to the evening that began it.
    final isAfterMidnight = current == PrayerService.maariv && now.hour < 12;
    final date = isAfterMidnight ? _shift(now, -1) : now;

    final times = _times(city, date);
    final marks = [
      for (final MapEntry(key: kind, value: time) in times.entries)
        // Midnight ends the Maariv window but is not a row of its own.
        if (kind != ZmanKind.chatzotNight)
          ZmanMark(kind, time, isPast: !now.isBefore(time)),
    ]..sort((a, b) => a.time.compareTo(b.time));

    return DayTimeline(
      now: now,
      current: current,
      entries: _withServices(marks, times),
      window: _window(
        current,
        now,
        times,
        nextAlot: _calendar(city, _shift(date, 1)).getAlos72(),
      ),
    );
  }

  SunTimes sunTimes({required City city, required DateTime date}) {
    final zc = _calendar(city, date);
    DateTime? here(DateTime? t) => t == null ? null : city.local(t);
    return SunTimes(
      sunrise: here(zc.getSunrise()),
      chatzot: here(zc.getChatzos()),
      sunset: here(zc.getSunset()),
    );
  }

  Map<ZmanKind, DateTime> _times(City city, DateTime date) {
    final zc = _calendar(city, date);
    final prayer = prayerZmanim.compute(city: city, date: date);
    return <ZmanKind, DateTime?>{
      ZmanKind.alot: zc.getAlos72(),
      ZmanKind.sunrise: zc.getSunrise(),
      ZmanKind.sofZmanShma: prayer.sofZmanShmaGra,
      ZmanKind.sofZmanTefila: prayer.sofZmanTfilaGra,
      ZmanKind.chatzot: zc.getChatzos(),
      ZmanKind.minchaGedola: zc.getMinchaGedola(),
      ZmanKind.minchaKetana: zc.getMinchaKetana(),
      ZmanKind.plagHamincha: zc.getPlagHamincha(),
      if (_lightsBeforeSunset(city, date))
        ZmanKind.candleLighting: zc.getCandleLighting(),
      ZmanKind.sunset: prayer.sunset,
      ZmanKind.tzeit: prayer.tzeit,
      ZmanKind.chatzotNight: prayer.chatzotNight,
    }.nonNulls.map((kind, time) => MapEntry(kind, city.local(time)));
  }

  /// Whether candles are lit before sunset today. When today is itself Shabbat
  /// or Yom Tov, lighting for the coming night is not before sunset, so no
  /// candle-lighting time is shown.
  bool _lightsBeforeSunset(City city, DateTime date) {
    final jc = JewishCalendar.fromDateTime(
      DateTime(date.year, date.month, date.day, 12),
    )..inIsrael = city.inIsrael;
    if (date.weekday == DateTime.saturday || jc.isYomTovAssurBemelacha()) {
      return false;
    }
    return date.weekday == DateTime.friday || jc.isErevYomTov();
  }

  /// Places each service right after the zman that opens its time.
  List<TimelineEntry> _withServices(
    List<ZmanMark> marks,
    Map<ZmanKind, DateTime> times,
  ) {
    const opensAfter = {
      PrayerService.shacharit: ZmanKind.sunrise,
      PrayerService.mincha: ZmanKind.minchaGedola,
      PrayerService.maariv: ZmanKind.tzeit,
    };
    const boundaries = {
      PrayerService.shacharit: ZmanKind.sofZmanTefila,
      PrayerService.mincha: ZmanKind.sunset,
      PrayerService.maariv: ZmanKind.tzeit,
    };

    final entries = <TimelineEntry>[...marks];
    for (final service in PrayerService.values) {
      final boundary = boundaries[service]!;
      final mark =
          ServiceMark(service, boundary: boundary, time: times[boundary]);
      final at = entries.indexWhere(
        (e) => e is ZmanMark && e.kind == opensAfter[service],
      );
      // Undefined zman (polar edge case): the service must still be reachable.
      at < 0 ? entries.add(mark) : entries.insert(at + 1, mark);
    }
    return entries;
  }

  PrayerWindow? _window(
    PrayerService current,
    DateTime now,
    Map<ZmanKind, DateTime> times, {
    required DateTime? nextAlot,
  }) {
    // Consecutive boundaries of each service; the window is the first stretch
    // that has not ended yet.
    final stops = <(ZmanKind, DateTime?)>[
      ...switch (current) {
        PrayerService.shacharit => [
            (ZmanKind.alot, times[ZmanKind.alot]),
            (ZmanKind.sofZmanTefila, times[ZmanKind.sofZmanTefila]),
            (ZmanKind.chatzot, times[ZmanKind.chatzot]),
          ],
        PrayerService.mincha => [
            (ZmanKind.chatzot, times[ZmanKind.chatzot]),
            (ZmanKind.minchaGedola, times[ZmanKind.minchaGedola]),
            (ZmanKind.sunset, times[ZmanKind.sunset]),
          ],
        PrayerService.maariv => [
            (ZmanKind.sunset, times[ZmanKind.sunset]),
            (ZmanKind.tzeit, times[ZmanKind.tzeit]),
            (ZmanKind.chatzotNight, times[ZmanKind.chatzotNight]),
            (ZmanKind.alot, nextAlot),
          ],
      },
    ];

    for (var i = 1; i < stops.length; i++) {
      final start = stops[i - 1].$2;
      final (kind, end) = stops[i];
      if (start == null || end == null) return null;
      if (now.isBefore(end)) {
        return PrayerWindow(start: start, end: end, endKind: kind);
      }
    }
    return null;
  }

  ComplexZmanimCalendar _calendar(City city, DateTime date) =>
      ComplexZmanimCalendar.intGeoLocation(GeoLocation.setLocation(
        city.name,
        city.latitude,
        city.longitude,
        date,
      ))
        ..setCandleLightingOffset(city.candleLightingMinutes.toDouble());

  static DateTime _shift(DateTime d, int days) =>
      DateTime(d.year, d.month, d.day + days, 12);
}

extension<K, V extends Object> on Map<K, V?> {
  Map<K, V> get nonNulls => {
        for (final MapEntry(:key, :value) in entries)
          if (value != null) key: value,
      };
}
