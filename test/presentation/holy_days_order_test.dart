import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siddur_am_israel_chai/domain/entities/user_context.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';

const _all = ['ashkenaz', 'sfard', 'edot_mizrach', 'chabad'];
const _notMizrach = ['ashkenaz', 'sfard', 'chabad'];

typedef _Prayer = ({List<String> ids, String text});

/// The order of prayer on fasts and festivals in Jerusalem.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<_Prayer> prayer(
    String service,
    DateTime day,
    String nusach, {
    PurimDate purim = PurimDate.fifteenth,
  }) async {
    SharedPreferences.setMockInitialValues(
        {'v1.settings.is_in_israel': true});
    // Maariv opens the day, on the evening before it.
    final now = service == 'maariv'
        ? DateTime(day.year, day.month, day.day - 1, 21)
        : DateTime(day.year, day.month, day.day, 11);
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider
          .overrideWithValue(await SharedPreferences.getInstance()),
      devDateTimeOverrideProvider.overrideWith((ref) => now),
    ]);
    addTearDown(c.dispose);
    c.read(nusachProvider.notifier).set(nusach);
    c.read(purimDateProvider.notifier).set(purim);
    final segments = await c.read(switch (service) {
      'maariv' => maarivProvider,
      'mincha' => minchaProvider,
      _ => shacharitProvider,
    }.future);
    return (
      ids: [for (final s in segments) s.id],
      text: segments
          .map((s) => s.resolvedText)
          .join(' ')
          .replaceAll(RegExp('[־\n]'), ' ')
          .replaceAll(RegExp('[^א-ת ]'), ''),
    );
  }

  group("Tisha B'Av", () {
    final day = DateTime(2027, 8, 12); // Thursday, 9 Av 5787

    test('has its own reading and haftarah, and Vayechal at Mincha', () async {
      for (final n in _all) {
        final s = await prayer('shacharit', day, n);
        expect(s.ids, contains('kriah_tisha_beav'), reason: n);
        expect(s.ids, isNot(contains('kriah_fast_day')), reason: n);
        expect(s.text, contains('כי תוליד בנים'), reason: n);
        expect(s.ids.indexOf('haftarah_tisha_beav'),
            greaterThan(s.ids.indexOf('kriah_tisha_beav')));
        expect((await prayer('mincha', day, n)).ids, contains('kriah_fast_day'),
            reason: n);
      }
    });

    test('tefillin are put on at Mincha', () async {
      for (final n in _notMizrach) {
        final s = await prayer('shacharit', day, n);
        expect(s.ids, isNot(contains('seder_tefillin')), reason: n);
        expect(s.ids, isNot(contains('seder_tzitzit_gadol')), reason: n);
        expect(s.ids, contains('tisha_beav_tefillin_note'), reason: n);
        expect((await prayer('mincha', day, n)).ids, contains('seder_tefillin'),
            reason: n);
      }
      final other = DateTime(2027, 8, 11);
      expect((await prayer('mincha', other, 'sfard')).ids,
          isNot(contains('seder_tefillin')));
    });

    test('when it is put off to Sunday', () async {
      final s = await prayer('shacharit', DateTime(2029, 7, 22), 'ashkenaz');
      expect(s.ids, contains('kriah_tisha_beav'));
    });
  });

  test('on a fast one says Anenu at Mincha only, but in Edot HaMizrach',
      () async {
    final day = DateTime(2028, 12, 28); // 10 Tevet
    const words = 'ביום צום תעניתנו';
    for (final n in _notMizrach) {
      expect((await prayer('maariv', day, n)).text, isNot(contains(words)),
          reason: n);
      final morning = await prayer('shacharit', day, n);
      // Once, by the leader of the prayer.
      expect(words.allMatches(morning.text).length, 1, reason: n);
      expect((await prayer('mincha', day, n)).text, contains(words), reason: n);
    }
    expect((await prayer('shacharit', day, 'edot_mizrach')).text,
        contains('צום התענית הזה'));
  });

  test('Avinu Malkeinu on Erev Yom Kippur only when it is a Friday', () async {
    for (final n in ['ashkenaz', 'sfard']) {
      expect((await prayer('shacharit', DateTime(2026, 9, 20), n)).ids,
          isNot(contains('avinu_malkeinu')), reason: n);
      expect((await prayer('mincha', DateTime(2026, 9, 20), n)).ids,
          isNot(contains('avinu_malkeinu')), reason: n);
      expect((await prayer('shacharit', DateTime(2028, 9, 29), n)).ids,
          contains('avinu_malkeinu'), reason: n);
    }
  });

  group('Purim', () {
    final fourteenth = DateTime(2029, 3, 1); // Thursday
    final fifteenth = DateTime(2029, 3, 2);

    test('is read on the day of the city, the other being ordinary', () async {
      for (final n in _all) {
        final jerusalem = await prayer('shacharit', fifteenth, n);
        expect(jerusalem.ids, containsAll(['kriah_purim', 'megillah_esther']),
            reason: n);
        expect(jerusalem.text, contains('על הנסים'), reason: n);

        final before = await prayer('shacharit', fourteenth, n);
        expect(before.ids, isNot(contains('kriah_purim')), reason: n);
        expect(before.ids, contains('kriat_hatorah_reading_text'), reason: n);
        expect(before.ids, isNot(contains('el_erech_apayim')), reason: n);

        final elsewhere = await prayer('shacharit', fifteenth, n,
            purim: PurimDate.fourteenth);
        expect(elsewhere.ids, isNot(contains('kriah_purim')), reason: n);
        expect(elsewhere.ids, isNot(contains('megillah_esther')), reason: n);
      }
    });

    test('elsewhere, a Monday that is Shushan Purim has the weekly reading',
        () async {
      final s = await prayer('shacharit', DateTime(2028, 3, 13), 'sfard',
          purim: PurimDate.fourteenth);
      expect(s.ids, contains('kriat_hatorah_reading_text'));
    });

    test('Edot HaMizrach has no Shehecheyanu on the Megillah by day', () async {
      final s = await prayer('shacharit', fifteenth, 'edot_mizrach');
      expect(s.ids, contains('megillah_brachot_lifnei_shnei'));
      expect(s.ids.indexOf('megillah_esther'),
          greaterThan(s.ids.indexOf('kriah_purim')));
    });
  });

  test('Ashkenaz says Lamenatzeach on days without Tachanun, but for some',
      () async {
    Future<bool> says(DateTime d, [String n = 'ashkenaz']) async =>
        (await prayer('shacharit', d, n)).ids.contains('lamenatzeach');
    for (final d in [
      DateTime(2027, 4, 12), // Nisan
      DateTime(2027, 5, 25), // Lag BaOmer
      DateTime(2029, 1, 31), // Tu BiShvat
      DateTime(2027, 8, 18), // 15 Av
    ]) {
      expect(await says(d), isTrue, reason: '$d');
      expect(await says(d, 'sfard'), isFalse, reason: '$d');
    }
    for (final d in [
      DateTime(2026, 12, 7), // Chanukah
      DateTime(2027, 2, 21), // Purim Katan
      DateTime(2027, 3, 23), // 14 Adar in Jerusalem
      DateTime(2027, 4, 21), // Erev Pesach
      DateTime(2027, 5, 7), // Rosh Chodesh
      DateTime(2026, 9, 20), // Erev Yom Kippur
      DateTime(2027, 8, 12), // Tisha B'Av
    ]) {
      expect(await says(d), isFalse, reason: '$d');
    }
  });

  test('Chabad says LeDavid until after Hoshana Rabbah', () async {
    for (final (d, says) in [
      (DateTime(2026, 9, 24), true),
      (DateTime(2026, 10, 2), true), // Hoshana Rabbah
      (DateTime(2026, 10, 5), false),
    ]) {
      expect((await prayer('shacharit', d, 'chabad')).ids.contains('ladavid'),
          says, reason: '$d');
    }
  });

  test('every nusach has Selichot on every minor fast', () async {
    for (final n in _all) {
      for (final (day, words) in [
        (DateTime(2028, 9, 24), 'גדליה'), // 4 Tishrei 5789, put off
        (DateTime(2028, 12, 28), 'טבת'),
        (DateTime(2027, 3, 22), 'אסתר'),
        (DateTime(2027, 7, 22), 'תמוז'),
      ]) {
        final s = await prayer('shacharit', day, n);
        expect(s.ids.any((id) => id.startsWith('selichot_')), isTrue,
            reason: '$n $day');
        if (n != 'edot_mizrach') {
          expect(s.text, contains(words), reason: '$n $day');
          expect(s.text, contains('עננו יהוה עננו'), reason: '$n $day');
        }
      }
    }
  });
}
