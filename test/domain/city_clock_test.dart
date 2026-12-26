import 'package:flutter_test/flutter_test.dart';

import 'package:siddur_am_israel_chai/core/data/cities.dart';
import 'package:siddur_am_israel_chai/domain/entities/city.dart';
import 'package:siddur_am_israel_chai/domain/entities/day_timeline.dart';
import 'package:siddur_am_israel_chai/domain/entities/reminder.dart';
import 'package:siddur_am_israel_chai/domain/services/calendar_service.dart';
import 'package:siddur_am_israel_chai/domain/services/city_clock.dart';
import 'package:siddur_am_israel_chai/domain/services/day_timeline_service.dart';
import 'package:siddur_am_israel_chai/domain/services/reminder_planner.dart';
import 'package:siddur_am_israel_chai/domain/services/service_time_resolver.dart';

/// These hold whatever the time zone of the computer that runs them.
void main() {
  final newYork = cityById('new_york');
  const here = City(
    id: 'gps',
    name: 'מיקום נוכחי',
    latitude: 32,
    longitude: 34.8,
    elevation: 0,
    candleLightingMinutes: 20,
    inIsrael: true,
  );

  String hm(DateTime t) => '${t.hour}:${t.minute.toString().padLeft(2, '0')}';

  test('every city of the list has a known zone', () {
    for (final city in kCities.where((c) => c.id != 'london')) {
      expect(city.timeZone, isNotNull, reason: city.id);
      final time = city.local(DateTime.utc(2027, 1, 1, 12));
      expect(time.timeZoneOffset, isNot(Duration.zero),
          reason: city.id, );
    }
  });

  test('the same moment, with the hour and the date of the city', () {
    final moment = DateTime.utc(2026, 12, 27, 2);
    final there = newYork.local(moment);
    expect((there.month, there.day, there.hour), (12, 26, 21));
    expect(there.isAtSameMomentAs(moment), isTrue);
    expect(newYork.when(DateTime(2026, 12, 26, 21)).isAtSameMomentAs(moment),
        isTrue);
  });

  test('summer time is that of the city', () {
    expect(newYork.local(DateTime.utc(2027, 3, 14, 6, 59)).hour, 1);
    expect(newYork.local(DateTime.utc(2027, 3, 14, 7)).hour, 3);
    // Israel changes on another day.
    final jerusalem = cityById('jerusalem');
    expect(jerusalem.local(DateTime.utc(2027, 3, 14, 7)).hour, 9);
    expect(jerusalem.local(DateTime.utc(2027, 3, 28, 7)).hour, 10);
  });

  test('where the phone is, its own clock is used', () {
    final moment = DateTime.utc(2027, 1, 1, 12);
    expect(here.local(moment), moment.toLocal());
    expect(here.differsFromPhone(moment), isFalse);
  });

  test('the calendar of New York shows its own hours', () {
    final day =
        const CalendarService().dayFor(DateTime(2027, 1, 15), newYork); // Friday
    String time(String label) =>
        hm(day.zmanim.firstWhere((z) => z.label == label).time!);
    expect(time('שקיעת החמה'), '16:53');
    expect(hm(day.shabbatZmanim.single.time!), '16:33');
  });

  test('the prayers of New York follow its hours and its date', () {
    // In Jerusalem it is already the 27th.
    final now = newYork.local(DateTime.utc(2026, 12, 27, 2));
    final resolver = ServiceTimeResolver(
      latitude: newYork.latitude,
      longitude: newYork.longitude,
    );
    expect(resolver.currentService(now), PrayerService.maariv);
    final timeline = const DayTimelineService()
        .build(city: newYork, now: now, current: PrayerService.maariv);
    final sunrise = timeline.entries
        .whereType<ZmanMark>()
        .firstWhere((m) => m.kind == ZmanKind.sunrise);
    expect((sunrise.time.day, sunrise.time.hour), (26, 7));
  });

  test('reminders name the hour of the city', () {
    final reminders = const ReminderPlanner().plan(
      city: newYork,
      now: newYork.when(DateTime(2027, 1, 15, 8)),
      nusach: 'ashkenaz',
      settings: const ReminderSettings(
        enabled: {ReminderKind.candleLighting},
        leadMinutes: 30,
      ),
    );
    expect(hm(reminders.first.deadline!), '16:33');
    expect(hm(reminders.first.at), '16:03');
  });
}
