import 'package:siddur_am_israel_chai/domain/entities/city.dart';
import 'package:siddur_am_israel_chai/domain/entities/day_timeline.dart';
import 'package:siddur_am_israel_chai/domain/services/day_timeline_service.dart';
import 'package:siddur_am_israel_chai/domain/services/service_time_resolver.dart';

/// A named time shown on the home-screen widget.
class WidgetZman {
  const WidgetZman(this.label, this.time);

  final String label;
  final DateTime time;
}

/// The zmanim of the coming days, enough to keep the widget right while the
/// app is not opened.
class WidgetSchedule {
  const WidgetSchedule({this.timeline = const DayTimelineService()});

  final DayTimelineService timeline;

  static const days = 14;

  /// The times that matter in daily life; the rest are in the app.
  static const _shown = {
    ZmanKind.sunrise,
    ZmanKind.sofZmanShma,
    ZmanKind.sofZmanTefila,
    ZmanKind.chatzot,
    ZmanKind.minchaGedola,
    ZmanKind.candleLighting,
    ZmanKind.sunset,
    ZmanKind.tzeit,
  };

  List<WidgetZman> build({
    required City city,
    required DateTime now,
    required String Function(ZmanKind) labelOf,
  }) =>
      [
        for (var i = 0; i < days; i++)
          for (final mark in timeline
              .build(
                city: city,
                now: DateTime(now.year, now.month, now.day + i, 12),
                current: PrayerService.mincha,
              )
              .entries
              .whereType<ZmanMark>())
            if (_shown.contains(mark.kind) && mark.time.isAfter(now))
              WidgetZman(labelOf(mark.kind), mark.time),
      ];
}
