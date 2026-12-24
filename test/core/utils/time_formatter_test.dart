import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/core/utils/time_formatter.dart';

void main() {
  test('hm pads and handles undefined times', () {
    expect(TimeFormatter.hm(DateTime(2026, 1, 1, 9, 7)), '09:07');
    expect(TimeFormatter.hm(null), '—');
  });

  test('duration shows hours and padded minutes', () {
    expect(TimeFormatter.duration(const Duration(hours: 3, minutes: 5)),
        '3:05');
    expect(TimeFormatter.duration(const Duration(minutes: 40)), '0:40');
  });
}
