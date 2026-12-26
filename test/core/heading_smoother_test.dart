import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/core/utils/heading_smoother.dart';

void main() {
  const frame = Duration(milliseconds: 16);

  test('shortestTurn crosses north the short way', () {
    expect(shortestTurn(350, 10), 20);
    expect(shortestTurn(10, 350), -20);
    expect(shortestTurn(-5, 355), 0);
    expect(shortestTurn(0, 180), 180);
  });

  group('HeadingSmoother', () {
    test('starts on the first reading', () {
      final s = HeadingSmoother()..advance(300, Duration.zero);
      expect(s.angle, -60);
    });

    test('glides across 0/360 without spinning round', () {
      final s = HeadingSmoother()..advance(358, Duration.zero);
      var last = s.angle;
      for (var i = 0; i < 120; i++) {
        s.advance(4, frame);
        expect((s.angle - last).abs(), lessThan(1));
        last = s.angle;
      }
      expect(s.angle, closeTo(4, 0.5));
    });

    test('a single wild reading moves the pointer only slightly', () {
      final s = HeadingSmoother()..advance(0, Duration.zero);
      s.advance(40, frame);
      expect(s.angle, lessThan(5));
    });

    test('rests while readings only jitter', () {
      final s = HeadingSmoother()..advance(20, Duration.zero);
      for (final r in [20.3, 19.7, 20.2, 19.8]) {
        s.advance(r, frame);
      }
      expect(s.angle, 20);
    });
  });

  test('FacingDetector does not flicker at the edge', () {
    final f = FacingDetector();
    expect(f.update(5.5), isFalse);
    expect(f.update(4.9), isTrue);
    for (final a in [5.2, 4.8, 6.0, -7.0, 366.0]) {
      expect(f.update(a), isFalse);
      expect(f.isFacing, isTrue);
    }
    expect(f.update(10), isTrue);
    expect(f.isFacing, isFalse);
  });

  test('dropDropouts hides a momentary loss but reports a missing compass',
      () async {
    expect(await dropDropouts(Stream.fromIterable([null, 10, null, 12])).toList(),
        [null, 10, 12]);
  });

  test('a device without a magnetometer is told apart from a still one',
      () async {
    const patience = Duration(milliseconds: 40);
    final never = StreamController<double?>();
    expect(await nullWhenSilent(never.stream, patience: patience).first, null);

    final still = StreamController<double?>();
    final seen = <double?>[];
    final sub =
        nullWhenSilent(still.stream, patience: patience).listen(seen.add);
    still.add(120);
    await Future<void>.delayed(patience * 3);
    expect(seen, [120]);
    await sub.cancel();
  });

  test('an unknown north is recognised however the screen is turned', () {
    for (final turn in [0, 90, 180, -90]) {
      expect(isUnknownNorth(-1.0 + turn), isTrue);
    }
    expect(isUnknownNorth(89.4), isFalse);
  });
}
