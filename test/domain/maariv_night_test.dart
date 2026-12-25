import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/domain/services/maariv_night.dart';

void main() {
  test('the night opens the next day, before and after nightfall alike', () {
    for (final hour in [15, 17, 20, 23]) {
      final night = MaarivNight.at(DateTime(2026, 12, 24, hour));
      expect(night.evening, DateTime(2026, 12, 24, 12));
      expect(night.hebrewDay, DateTime(2026, 12, 25, 12));
    }
  });

  test('after midnight it is still the same night, across a year end', () {
    final night = MaarivNight.at(DateTime(2027, 1, 1, 1, 30));
    expect(night.evening, DateTime(2026, 12, 31, 12));
    expect(night.hebrewDay, DateTime(2027, 1, 1, 12));
  });

  test('Motzaei Shabbat lasts all night and is not Friday night', () {
    bool at(int day, int hour) =>
        MaarivNight.at(DateTime(2026, 12, day, hour)).isMotzaeiShabbat;
    expect(at(26, 17), isTrue);
    expect(at(26, 23), isTrue);
    expect(at(27, 2), isTrue);
    expect(at(25, 20), isFalse);
    expect(at(27, 18), isFalse);
  });

  test('אתה חוננתנו is said after Shabbat and Yom Tov, into a weekday', () {
    bool says(DateTime evening, {bool inIsrael = true}) =>
        MaarivNight.at(evening.add(const Duration(hours: 20)))
            .saysAtahChonantanu(inIsrael: inIsrael);

    expect(says(DateTime(2026, 12, 26)), isTrue); // Shabbat
    expect(says(DateTime(2026, 12, 24)), isFalse); // Thursday
    expect(says(DateTime(2026, 12, 25)), isFalse); // Friday night

    // Pesach 5787: 15 Nisan is Thursday 22 April 2027.
    expect(says(DateTime(2027, 4, 22)), isTrue); // into Chol HaMoed
    expect(says(DateTime(2027, 4, 22), inIsrael: false), isFalse); // 2nd day
    expect(says(DateTime(2027, 4, 21)), isFalse); // the Seder night itself
    expect(says(DateTime(2027, 4, 28)), isTrue); // 7th day, Wednesday
    expect(says(DateTime(2027, 4, 28), inIsrael: false), isFalse); // 8th day
    expect(says(DateTime(2027, 4, 29), inIsrael: false), isTrue);

    // Yom Tov on Friday leads into Shabbat: Shavuot 5787 is Friday 11 June.
    expect(says(DateTime(2027, 6, 11)), isFalse);
    // Yom Kippur 5788 is Monday 11 October 2027.
    expect(says(DateTime(2027, 10, 11)), isTrue);
  });
}
