import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/core/data/cities.dart';
import 'package:siddur_am_israel_chai/domain/entities/day_timeline.dart';
import 'package:siddur_am_israel_chai/domain/services/widget_schedule.dart';

void main() {
  final now = DateTime(2026, 12, 24, 13);
  final zmanim = const WidgetSchedule().build(
    city: cityById('jerusalem'),
    now: now,
    labelOf: (kind) => kind.name,
  );

  test('starts with the next zman and runs in order for two weeks', () {
    expect(zmanim.first.label, ZmanKind.sunset.name);
    for (var i = 1; i < zmanim.length; i++) {
      expect(zmanim[i].time.isAfter(zmanim[i - 1].time), isTrue);
    }
    expect(zmanim.last.time.difference(now).inDays, greaterThanOrEqualTo(12));
  });

  test('candle lighting appears on Fridays only', () {
    final candles =
        zmanim.where((z) => z.label == ZmanKind.candleLighting.name);
    expect(candles.map((z) => z.time.weekday), everyElement(DateTime.friday));
    expect(candles, hasLength(2));
  });
}
