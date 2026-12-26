import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const nusachim = ['ashkenaz', 'sfard', 'edot_mizrach', 'chabad'];

  Future<ProviderContainer> containerAt(DateTime now, String nusach) async {
    SharedPreferences.setMockInitialValues({});
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider
          .overrideWithValue(await SharedPreferences.getInstance()),
      devDateTimeOverrideProvider.overrideWith((ref) => now),
    ]);
    addTearDown(c.dispose);
    c.read(nusachProvider.notifier).set(nusach);
    return c;
  }

  Future<String> maarivAt(DateTime now, String nusach) async {
    final c = await containerAt(now, nusach);
    final segments = await c.read(maarivProvider.future);
    return segments.map((s) => '${s.id}: ${s.resolvedText}').join('\n');
  }

  // Letters only, so the checks do not depend on the vowel signs.
  String letters(String s) => s.replaceAll(RegExp('[^א-ת ]'), '');

  for (final nusach in nusachim) {
    test('$nusach: Motzaei Shabbat additions last all night', () async {
      for (final now in [
        DateTime(2026, 12, 26, 17, 5), // before 8.5° nightfall
        DateTime(2026, 12, 26, 17, 40), // after it
        DateTime(2026, 12, 27, 0, 30),
      ]) {
        final text = await maarivAt(now, nusach);
        expect(letters(text), contains('חוננתנו'), reason: '$now');
        expect(text, contains('vihi_noam'), reason: '$now');
      }
    });

    test('$nusach: no Motzaei Shabbat additions on other nights', () async {
      for (final now in [
        DateTime(2026, 12, 25, 20), // Friday night
        DateTime(2026, 12, 27, 18), // Sunday night
      ]) {
        final text = await maarivAt(now, nusach);
        expect(letters(text), isNot(contains('חוננתנו')), reason: '$now');
      }
    });

    test('$nusach: Rosh Chodesh is said from sunset, not from nightfall',
        () async {
      // The evening opening 30 Shvat 5787, first day of Rosh Chodesh Adar I.
      final early = await maarivAt(DateTime(2027, 2, 6, 17, 35), nusach);
      final late = await maarivAt(DateTime(2027, 2, 6, 19), nusach);
      expect(letters(early), contains('יעלה ויבא'));
      expect(early, late);
      // The evening that ends the second day.
      final after = await maarivAt(DateTime(2027, 2, 8, 17, 35), nusach);
      expect(letters(after), isNot(contains('יעלה ויבא')));
    });
  }

  for (final nusach in nusachim) {
    test('$nusach: after Yom Tov, אתה חוננתנו without ויהי נועם', () async {
      // Motzaei the seventh day of Pesach 5787, a Wednesday night.
      final text = await maarivAt(DateTime(2027, 4, 28, 20), nusach);
      expect(letters(text), contains('חוננתנו'));
      expect(text, isNot(contains('vihi_noam')));
    });
  }

  test('the omer count is the one of the coming night', () async {
    // 15 Nisan 5787 is 22 April 2027; its night's end opens day 1.
    final c = await containerAt(DateTime(2027, 4, 22, 19, 25), 'ashkenaz');
    expect(c.read(maarivContextProvider).omerDay, 1);
  });

  test('daytime prayers keep the current day until nightfall', () async {
    final c = await containerAt(DateTime(2027, 2, 6, 16), 'ashkenaz');
    expect(c.read(userContextProvider).activeFlags,
        isNot(contains('yaaleh_veyavo')));
    expect(c.read(maarivContextProvider).activeFlags,
        contains('yaaleh_veyavo'));
  });
}
