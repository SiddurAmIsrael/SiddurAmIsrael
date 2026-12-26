import 'package:flutter_test/flutter_test.dart';
import 'package:kosher_dart/kosher_dart.dart';
import 'package:siddur_am_israel_chai/domain/entities/user_context.dart';
import 'package:siddur_am_israel_chai/domain/services/halachic_calendar_service.dart';
import 'package:siddur_am_israel_chai/domain/services/tikkun_chatzot.dart';

void main() {
  const rachel = 'tikkun_rachel';
  const leah = 'tikkun_leah';
  const vidui = 'tikkun_vidui';

  /// The flags of the night that opens [day] of [month].
  Set<String> on(
    int year,
    int month,
    int day, {
    bool inIsrael = true,
    String nusach = 'edot_mizrach',
  }) {
    final date = JewishDate.initDate(
      jewishYear: year,
      jewishMonth: month,
      jewishDayOfMonth: day,
    ).getGregorianCalendar();
    final noon = DateTime(date.year, date.month, date.day, 12);
    final base = UserContext(nusach: nusach, isInIsrael: inIsrael);
    final flags = const HalachicCalendarService().flagsFor(noon, base).flags;
    return const TikkunChatzot().flagsFor(
      noon,
      base.copyWith(activeFlags: flags),
    );
  }

  test('an ordinary night has both parts and the confession', () {
    expect(on(5787, JewishDate.CHESHVAN, 9), {rachel, leah, vidui});
  });

  test('neither part on Shabbat, Yom Tov and Chol HaMoed Pesach', () {
    expect(on(5787, JewishDate.CHESHVAN, 13), {'tikkun_none'}); // Shabbat
    expect(on(5787, JewishDate.TISHREI, 1), {'tikkun_none'});
    expect(on(5787, JewishDate.TISHREI, 10), {'tikkun_none'});
    expect(on(5787, JewishDate.NISSAN, 18), {'tikkun_none'});
  });

  test('in Chabad Tikkun Leah also on Shabbat and Yom Tov', () {
    for (final (month, day) in [
      (JewishDate.CHESHVAN, 13), // Shabbat
      (JewishDate.TISHREI, 1),
      (JewishDate.NISSAN, 18),
    ]) {
      expect(on(5787, month, day, nusach: 'chabad'), {leah});
    }
    expect(on(5787, JewishDate.CHESHVAN, 9, nusach: 'chabad'),
        {rachel, leah, vidui});
    expect(on(5787, JewishDate.AV, 9, nusach: 'chabad'), {rachel});
  });

  test('the second day of Yom Tov counts only outside Israel', () {
    expect(on(5788, JewishDate.SIVAN, 7), {leah});
    expect(on(5788, JewishDate.SIVAN, 7, inIsrael: false), {'tikkun_none'});
  });

  test('Tikkun Rachel alone on Tisha B\'Av', () {
    expect(on(5787, JewishDate.AV, 9), {rachel});
  });

  test('Tikkun Leah alone without Tachanun', () {
    expect(on(5787, JewishDate.KISLEV, 27), {leah}); // Chanukah
    expect(on(5787, JewishDate.TISHREI, 18), {leah}); // Chol HaMoed Sukkot
  });

  test('the Omer and the Ten Days keep the confession but not Rachel', () {
    expect(on(5787, JewishDate.IYAR, 10), {leah, vidui});
    expect(on(5787, JewishDate.TISHREI, 5), {leah, vidui});
  });

  test('in a shemitah year Rachel is said only outside Israel', () {
    expect(on(5789, JewishDate.CHESHVAN, 9), {leah, vidui});
    expect(on(5789, JewishDate.CHESHVAN, 9, inIsrael: false), {
      rachel,
      leah,
      vidui,
    });
  });
}
