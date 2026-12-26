import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/domain/entities/day_timeline.dart';
import 'package:siddur_am_israel_chai/domain/services/city_clock.dart';
import 'package:siddur_am_israel_chai/domain/services/day_timeline_service.dart';
import 'package:siddur_am_israel_chai/presentation/providers/calendar_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';

final dayTimelineServiceProvider =
    Provider<DayTimelineService>((ref) => const DayTimelineService());

/// The current time, refreshed while a screen that shows it is alive. Kept
/// apart from [effectiveNowProvider], which prayer content depends on: a clock
/// tick must never rebuild a prayer that is being read.
final clockProvider = StreamProvider.autoDispose<DateTime>((ref) {
  final city = ref.watch(effectiveCityProvider);
  final override = ref.watch(devDateTimeOverrideProvider);
  if (override != null) return Stream.value(city.when(override));
  return Stream.periodic(
    const Duration(seconds: 20),
    (_) => city.local(DateTime.now()),
  );
});

/// "Now" for widgets that place it on a scale or count down from it.
final displayNowProvider = Provider.autoDispose<DateTime>((ref) =>
    ref.watch(clockProvider).valueOrNull ?? ref.watch(effectiveNowProvider));

final dayTimelineProvider = Provider.autoDispose<DayTimeline>((ref) {
  final now = ref.watch(displayNowProvider);
  return ref.watch(dayTimelineServiceProvider).build(
        city: ref.watch(effectiveCityProvider),
        now: now,
        current: ref.watch(serviceTimeResolverProvider).currentService(now),
      );
});

/// Sunrise, midday and sunset of [date] at the effective city.
final sunTimesProvider = Provider.autoDispose.family<SunTimes, DateTime>(
  (ref, date) => ref
      .watch(dayTimelineServiceProvider)
      .sunTimes(city: ref.watch(effectiveCityProvider), date: date),
);
