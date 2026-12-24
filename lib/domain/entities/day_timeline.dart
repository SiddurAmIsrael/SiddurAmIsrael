import 'package:siddur_am_israel_chai/domain/services/service_time_resolver.dart';

/// A halachic time shown as a mark on the day timeline.
enum ZmanKind {
  alot,
  sunrise,
  sofZmanShma,
  sofZmanTefila,
  chatzot,
  minchaGedola,
  minchaKetana,
  plagHamincha,
  candleLighting,
  sunset,
  tzeit,
  chatzotNight,
}

/// One row of the day timeline: either a zman or a prayer service.
sealed class TimelineEntry {
  const TimelineEntry();
}

class ZmanMark extends TimelineEntry {
  const ZmanMark(this.kind, this.time, {required this.isPast});

  final ZmanKind kind;
  final DateTime time;
  final bool isPast;
}

class ServiceMark extends TimelineEntry {
  const ServiceMark(this.service, {required this.boundary, this.time});

  final PrayerService service;

  /// The zman that bounds the service: its latest time for Shacharit and
  /// Mincha, its earliest time for Maariv.
  final ZmanKind boundary;
  final DateTime? time;
}

/// The stretch of time the user is in now, ending at the next relevant zman.
class PrayerWindow {
  const PrayerWindow({
    required this.start,
    required this.end,
    required this.endKind,
  });

  final DateTime start;
  final DateTime end;
  final ZmanKind endKind;

  Duration remaining(DateTime now) {
    final left = end.difference(now);
    return left.isNegative ? Duration.zero : left;
  }

  double progress(DateTime now) {
    final total = end.difference(start).inSeconds;
    if (total <= 0) return 1;
    return (now.difference(start).inSeconds / total).clamp(0.0, 1.0);
  }
}

/// The whole day laid out in order, with the current service resolved.
class DayTimeline {
  const DayTimeline({
    required this.now,
    required this.current,
    required this.entries,
    this.window,
  });

  final DateTime now;
  final PrayerService current;
  final List<TimelineEntry> entries;

  /// Null only when the zmanim are undefined (polar edge case).
  final PrayerWindow? window;
}

/// Sunrise, midday and sunset of one day.
class SunTimes {
  const SunTimes({this.sunrise, this.chatzot, this.sunset});

  final DateTime? sunrise;
  final DateTime? chatzot;
  final DateTime? sunset;

  /// Position of [now] between sunrise (0) and sunset (1); null when the sun
  /// is down or the times are undefined.
  double? progress(DateTime now) {
    final rise = sunrise, set = sunset;
    if (rise == null || set == null) return null;
    if (now.isBefore(rise) || !now.isBefore(set)) return null;
    return now.difference(rise).inSeconds / set.difference(rise).inSeconds;
  }

  Duration? get dayLength {
    final rise = sunrise, set = sunset;
    return rise == null || set == null ? null : set.difference(rise);
  }
}
