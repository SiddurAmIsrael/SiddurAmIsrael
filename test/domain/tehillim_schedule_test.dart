import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim.dart';
import 'package:siddur_am_israel_chai/domain/services/tehillim_schedule.dart';

void main() {
  const schedule = TehillimSchedule();
  final wholeBook = [for (var c = 1; c <= 150; c++) c];

  List<int> chaptersOf(Iterable<TehillimPortion> portions) =>
      [for (final p in portions) ...p.passages.map((x) => x.chapter)];

  test('a month covers the whole book in order, with 119 over two days', () {
    for (final days in [29, 30]) {
      final chapters = chaptersOf([
        for (var d = 1; d <= days; d++)
          schedule.forMonthDay(d, daysInMonth: days),
      ]);
      expect(chapters, [...wholeBook.take(119), 119, ...wholeBook.skip(119)]);
    }
    final first = schedule.forMonthDay(25, daysInMonth: 30).first;
    final second = schedule.forMonthDay(26, daysInMonth: 30).first;
    expect((first.fromVerse, first.toVerse), (1, 96));
    expect((second.fromVerse, second.toVerse), (97, null));
  });

  test('a week covers the whole book in order, from Sunday to Shabbat', () {
    expect(
      chaptersOf([
        for (final d in [7, 1, 2, 3, 4, 5, 6]) schedule.forWeekday(d),
      ]),
      wholeBook,
    );
  });

  test('known portions', () {
    expect(schedule.forMonthDay(1, daysInMonth: 30),
        TehillimPortion.chapters(1, 9));
    expect(schedule.forMonthDay(20, daysInMonth: 30),
        TehillimPortion.chapters(97, 103));
    expect(schedule.forMonthDay(29, daysInMonth: 30),
        TehillimPortion.chapters(140, 144));
    expect(schedule.forMonthDay(29, daysInMonth: 29),
        TehillimPortion.chapters(140, 150));
    expect(schedule.forWeekday(DateTime.saturday),
        TehillimPortion.chapters(120, 150));
  });
}
