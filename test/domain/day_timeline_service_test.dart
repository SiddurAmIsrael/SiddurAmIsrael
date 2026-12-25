import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/core/data/cities.dart';
import 'package:siddur_am_israel_chai/domain/entities/day_timeline.dart';
import 'package:siddur_am_israel_chai/domain/services/day_timeline_service.dart';
import 'package:siddur_am_israel_chai/domain/services/prayer_zmanim_service.dart';
import 'package:siddur_am_israel_chai/domain/services/service_time_resolver.dart';

void main() {
  const service = DayTimelineService();
  final jerusalem = cityById('jerusalem');

  DayTimeline build(DateTime now, PrayerService current) =>
      service.build(city: jerusalem, now: now, current: current);

  List<ZmanMark> marks(DayTimeline t) =>
      t.entries.whereType<ZmanMark>().toList();
  bool has(DayTimeline t, ZmanKind k) => marks(t).any((m) => m.kind == k);

  // Thursday 24 Dec 2026, 14 Tevet.
  final noonish = DateTime(2026, 12, 24, 13, 20);

  test('zmanim are in chronological order', () {
    final times = marks(build(noonish, PrayerService.mincha))
        .map((m) => m.time)
        .toList();
    expect(times, [...times]..sort());
    expect(times.length, greaterThanOrEqualTo(10));
  });

  test('each service follows the zman that opens it', () {
    final e = build(noonish, PrayerService.mincha).entries;
    ZmanKind before(PrayerService s) =>
        (e[e.indexWhere((x) => x is ServiceMark && x.service == s) - 1]
                as ZmanMark)
            .kind;
    expect(before(PrayerService.shacharit), ZmanKind.sunrise);
    expect(before(PrayerService.mincha), ZmanKind.minchaGedola);
    expect(before(PrayerService.maariv), ZmanKind.tzeit);
  });

  test('past and future marks are split at now', () {
    for (final m in marks(build(noonish, PrayerService.mincha))) {
      expect(m.isPast, !noonish.isBefore(m.time), reason: m.kind.name);
    }
  });

  test('Mincha counts down to sunset', () {
    final t = build(noonish, PrayerService.mincha);
    expect(t.window!.endKind, ZmanKind.sunset);
    expect(t.window!.remaining(noonish).inMinutes, inInclusiveRange(190, 210));
    expect(t.window!.progress(noonish), inExclusiveRange(0.1, 0.5));
  });

  test('between chatzot and Mincha Gedola the window ends at Mincha Gedola', () {
    final now = DateTime(2026, 12, 24, 11, 50);
    expect(build(now, PrayerService.mincha).window!.endKind,
        ZmanKind.minchaGedola);
  });

  test('Shacharit counts to sof zman tefila, then to chatzot', () {
    expect(
        build(DateTime(2026, 12, 24, 8), PrayerService.shacharit)
            .window!
            .endKind,
        ZmanKind.sofZmanTefila);
    expect(
        build(DateTime(2026, 12, 24, 10, 30), PrayerService.shacharit)
            .window!
            .endKind,
        ZmanKind.chatzot);
  });

  test('Maariv after midnight stays on the evening that began it', () {
    final now = DateTime(2026, 12, 25, 1, 30);
    final t = build(now, PrayerService.maariv);
    expect(marks(t).every((m) => m.isPast), isTrue);
    expect(marks(t).last.time.day, 24);
    expect(t.window!.endKind, ZmanKind.alot);
    expect(t.window!.end.day, 25);
  });

  test('tzeit agrees with the note shown inside Maariv', () {
    final tzeit = marks(build(noonish, PrayerService.mincha))
        .firstWhere((m) => m.kind == ZmanKind.tzeit)
        .time;
    expect(
        tzeit,
        const PrayerZmanimService()
            .compute(city: jerusalem, date: noonish)
            .tzeit);
  });

  group('candle lighting', () {
    test('absent on a weekday, present on Friday before sunset', () {
      expect(has(build(noonish, PrayerService.mincha), ZmanKind.candleLighting),
          isFalse);
      final fri = build(DateTime(2026, 12, 25, 13), PrayerService.mincha);
      final byKind = {for (final m in marks(fri)) m.kind: m.time};
      expect(
          byKind[ZmanKind.sunset]!
              .difference(byKind[ZmanKind.candleLighting]!)
              .inMinutes,
          jerusalem.candleLightingMinutes);
    });

    test('absent on Shabbat', () {
      expect(
          has(build(DateTime(2026, 12, 26, 13), PrayerService.mincha),
              ZmanKind.candleLighting),
          isFalse);
    });

    test('present on erev Yom Kippur', () {
      // 9 Tishrei 5787 = Sunday 20 Sep 2026.
      expect(
          has(build(DateTime(2026, 9, 20, 14), PrayerService.mincha),
              ZmanKind.candleLighting),
          isTrue);
    });

    test('absent on the first day of Rosh Hashanah', () {
      // 1 Tishrei 5786 = Tuesday 23 Sep 2025; lighting is after nightfall.
      expect(
          has(build(DateTime(2025, 9, 23, 14), PrayerService.mincha),
              ZmanKind.candleLighting),
          isFalse);
    });
  });

  test('sun progress runs from sunrise to sunset only', () {
    final sun = service.sunTimes(city: jerusalem, date: noonish);
    expect(sun.progress(noonish), inExclusiveRange(0.6, 0.75));
    expect(sun.progress(DateTime(2026, 12, 24, 5)), isNull);
    expect(sun.progress(DateTime(2026, 12, 24, 20)), isNull);
    expect(sun.dayLength!.inHours, 10);
  });
}
