import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/domain/entities/assembled_segment.dart';
import 'package:siddur_am_israel_chai/domain/entities/day_flags.dart';
import 'package:siddur_am_israel_chai/domain/services/today_summary.dart';

void main() {
  AssembledSegment seg(String id, {String text = 'x', bool isToday = false}) =>
      AssembledSegment(id: id, resolvedText: text, isToday: isToday);

  List<TodayChange> of(List<AssembledSegment> s,
          {List<String> flags = const [], bool tachanun = true}) =>
      const TodaySummary()
          .of(s, activeFlags: flags, isTachanunService: tachanun);

  test('an ordinary prayer has nothing to announce', () {
    expect(of([seg('amidah_retzeh'), seg('hallel')]), isEmpty);
  });

  test('insertions are named once, in the order they are said', () {
    expect(
      of([
        seg('amidah_retzeh', text: 'א <today>ב</today>'),
        seg('amidah_modim', text: '<today>ב</today>'),
        seg('hallel_half', isToday: true),
        seg('hallel_rc_psukim', isToday: true),
      ], flags: [DayFlag.skipTachanun, DayFlag.alHaNisim]),
      [
        TodayChange.noTachanun,
        TodayChange.yaalehVeyavo,
        TodayChange.alHanisim,
        TodayChange.halfHallel,
      ],
    );
  });

  test('no Tachanun is announced only where Tachanun belongs', () {
    expect(of([], flags: [DayFlag.skipTachanun], tachanun: false), isEmpty);
  });

  test("Musaf's Amidah is not mistaken for the Ten Days' additions", () {
    expect(
      of([
        seg('amidah_musaf_middle', isToday: true),
        seg('amidah_avot', isToday: true),
        seg('amidah_gevurot', isToday: true),
      ]),
      [TodayChange.musaf],
    );
  });
}
