import 'package:flutter_test/flutter_test.dart';

import 'package:siddur_am_israel_chai/core/data/cities.dart';
import 'package:siddur_am_israel_chai/domain/services/calendar_service.dart';

/// The sun as computed by an independent astronomical library (PyEphem, which
/// uses the VSOP87 theory), against the zmanim of the app.
void main() {
  // City, day, sun 11° below the horizon, sunrise, sunset (UTC).
  const reference = [
    ('jerusalem', '2026-12-21', '2026-12-21T03:42:31Z', '2026-12-21T04:34:56Z', '2026-12-21T14:39:23Z'),
    ('jerusalem', '2027-03-21', '2027-03-21T02:54:21Z', '2027-03-21T03:42:16Z', '2027-03-21T15:51:02Z'),
    ('jerusalem', '2027-06-21', '2027-06-21T01:37:22Z', '2027-06-21T02:34:06Z', '2027-06-21T16:47:41Z'),
    ('jerusalem', '2027-09-23', '2027-09-23T02:39:43Z', '2027-09-23T03:27:42Z', '2027-09-23T15:35:03Z'),
    ('new_york', '2026-12-21', '2026-12-21T11:16:44Z', '2026-12-21T12:16:35Z', '2026-12-21T21:31:48Z'),
    ('new_york', '2027-03-21', '2027-03-21T10:04:10Z', '2027-03-21T10:58:04Z', '2027-03-21T23:09:01Z'),
    ('new_york', '2027-06-21', '2027-06-21T08:16:23Z', '2027-06-21T09:24:59Z', '2027-06-22T00:30:41Z'),
    ('new_york', '2027-09-23', '2027-09-23T09:50:24Z', '2027-09-23T10:44:21Z', '2027-09-23T22:51:45Z'),
    ('london', '2026-12-21', '2026-12-21T06:47:12Z', '2026-12-21T08:03:45Z', '2026-12-21T15:53:24Z'),
    ('london', '2027-03-21', '2027-03-21T04:55:42Z', '2027-03-21T06:01:41Z', '2027-03-21T18:14:49Z'),
    ('london', '2027-06-21', '2027-06-21T01:56:01Z', '2027-06-21T03:43:03Z', '2027-06-21T20:21:30Z'),
    ('london', '2027-09-23', '2027-09-23T04:41:33Z', '2027-09-23T05:47:41Z', '2027-09-23T17:57:14Z'),
  ];

  test('dawn, sunrise and sunset are right to within 10 seconds', () {
    for (final (id, date, misheyakir, sunrise, sunset) in reference) {
      final day = const CalendarService()
          .dayFor(DateTime.parse('$date 12:00'), cityById(id));
      for (final (label, expected) in [
        ('זמן טלית ותפילין', misheyakir),
        ('הנץ החמה', sunrise),
        ('שקיעת החמה', sunset),
      ]) {
        final actual = day.zmanim.firstWhere((z) => z.label == label).time!;
        expect(
          actual.difference(DateTime.parse(expected)).inSeconds.abs(),
          lessThanOrEqualTo(10),
          reason: '$id $date $label',
        );
      }
    }
  });
}
