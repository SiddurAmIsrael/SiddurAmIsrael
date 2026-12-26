import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siddur_am_israel_chai/domain/entities/assembled_segment.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';

import '../support/app_harness.dart';

/// What is said only in the reader's repetition stands in its place inside the
/// Amidah, which itself appears once.
void main() {
  setUpAll(loadAppFonts);

  const nuschaot = ['ashkenaz', 'sfard', 'edot_mizrach', 'chabad'];
  final weekday = DateTime(2026, 12, 23, 9);
  final roshChodesh = DateTime(2027, 2, 8, 9);
  final fast = DateTime(2027, 7, 22, 9);
  final tenDays = DateTime(2027, 10, 5, 9);

  Future<List<AssembledSegment>> prayer(
    FutureProvider<List<AssembledSegment>> provider,
    String nusach,
    DateTime now, {
    bool isMinyan = true,
    bool isWithoutKohanim = false,
    String city = 'jerusalem',
  }) async {
    SharedPreferences.setMockInitialValues({
      'v1.settings.nusach': nusach,
      'v1.settings.location_city': city,
    });
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(
          await SharedPreferences.getInstance(),
        ),
        devDateTimeOverrideProvider.overrideWith((ref) => now),
      ],
    );
    addTearDown(container.dispose);
    container.read(withMinyanProvider.notifier).set(isMinyan);
    container.listen(einKohanimProvider, (_, __) {});
    container.read(einKohanimProvider.notifier).state = isWithoutKohanim;
    return container.read(provider.future);
  }

  List<String> ids(List<AssembledSegment> segments) => [
    for (final s in segments) s.id,
  ];

  String groupText(List<AssembledSegment> segments, String group) => segments
      .where((s) => s.groupId == group)
      .map((s) => s.resolvedText)
      .join('\n');

  for (final nusach in nuschaot) {
    test('$nusach: the Amidah appears once, with its additions', () async {
      for (final provider in [shacharitProvider, minchaProvider]) {
        final all = ids(await prayer(provider, nusach, weekday));
        for (final id in ['amidah_avot', 'amidah_refuah', 'amidah_modim']) {
          expect(all.where((x) => x == id), hasLength(1), reason: id);
        }
        expect(all.indexOf('kedushah'), all.indexOf('amidah_gevurot') + 1);
        expect(all.indexOf('modim_derabanan'), all.indexOf('amidah_modim') - 1);
      }
      final shacharit = ids(await prayer(shacharitProvider, nusach, weekday));
      expect(
        shacharit.indexOf('birkat_kohanim_bracha'),
        inExclusiveRange(
          shacharit.indexOf('amidah_modim'),
          shacharit.indexOf('amidah_shalom'),
        ),
      );
      final mincha = ids(await prayer(minchaProvider, nusach, weekday));
      expect(mincha, isNot(contains('birkat_kohanim_bracha')));
    });

    test('$nusach: nothing is added at Maariv or without a minyan', () async {
      for (final segments in [
        await prayer(maarivProvider, nusach, weekday),
        await prayer(shacharitProvider, nusach, weekday, isMinyan: false),
      ]) {
        for (final g in ['kedushah', 'modim_derabanan', 'nesiat_kapayim']) {
          expect(groupText(segments, g), isEmpty, reason: g);
        }
        expect(ids(segments), contains('amidah_kedushah_hashem'));
      }
    });

    test('$nusach: Musaf has its own kedushah', () async {
      final segments = await prayer(shacharitProvider, nusach, roshChodesh);
      final all = ids(segments);
      final musaf = segments.sublist(all.lastIndexOf('amidah_gevurot'));
      expect(all.where((x) => x == 'amidah_avot'), hasLength(2));
      final text = groupText(musaf, 'kedushah');
      expect(
        text,
        contains(nusach == 'ashkenaz' ? 'נְקַדֵּשׁ' : 'כֶּֽתֶר יִתְּנוּ'),
      );
      expect('קָדוֹשׁ קָדוֹשׁ קָדוֹשׁ יְהֹוָה'.allMatches(text), hasLength(1));
      expect(groupText(musaf, 'modim_derabanan'), isNotEmpty);
      final tail = ids(musaf);
      expect(
        tail.indexOf('birkat_kohanim_bracha'),
        lessThan(tail.indexOf('amidah_shalom')),
      );
    });

    test('$nusach: on a fast the reader says Anenu', () async {
      for (final provider in [shacharitProvider, minchaProvider]) {
        final segments = await prayer(provider, nusach, fast);
        final all = ids(segments);
        expect(
          all.indexOf('anenu_shliach_tzibur'),
          all.indexOf('amidah_geula') + 1,
        );
        expect(
          groupText(segments, 'anenu_shliach_tzibur').trim(),
          endsWith('בְּעֵת צָרָה:'),
        );
      }
      final mincha = await prayer(minchaProvider, nusach, fast);
      expect(groupText(mincha, 'nesiat_kapayim'), contains('יְבָרֶכְךָ'));
      expect(
        groupText(mincha, 'nesiat_kapayim').contains('שִׂים שָׁלוֹם'),
        nusach == 'ashkenaz',
      );
    });

    test('$nusach: abroad the kohanim bless by custom only', () async {
      final isCustom = nusach == 'edot_mizrach';
      for (final (provider, day) in [
        (shacharitProvider, weekday),
        (minchaProvider, fast),
      ]) {
        final segments = await prayer(provider, nusach, day, city: 'new_york');
        final text = groupText(segments, 'nesiat_kapayim');
        expect(text, contains('יְבָרֶכְךָ'));
        expect(text.contains('אֲשֶׁר קִדְּשָׁנוּ'), isCustom);
        expect(text.contains('הַמְּשֻׁלֶּֽשֶׁת'), !isCustom);
        expect(ids(segments).contains('inline_toggle_kohanim'), isCustom);
      }
    });

    test('$nusach: without kohanim the reader says the verses', () async {
      final segments = await prayer(
        shacharitProvider,
        nusach,
        weekday,
        isWithoutKohanim: true,
      );
      final text = groupText(segments, 'nesiat_kapayim');
      expect(text, contains('הַמְּשֻׁלֶּֽשֶׁת'));
      expect(text, isNot(contains('אֲשֶׁר קִדְּשָׁנוּ')));
    });
  }

  test('ashkenaz: the reader ends the kedushah as the days require', () async {
    final weekdayText = groupText(
      await prayer(shacharitProvider, 'ashkenaz', weekday),
      'kedushah',
    );
    expect(weekdayText, contains('לְדוֹר וָדוֹר נַגִּיד'));
    expect(weekdayText, contains('הָאֵל הַקָּדוֹשׁ'));
    final tenDaysText = groupText(
      await prayer(shacharitProvider, 'ashkenaz', tenDays),
      'kedushah',
    );
    expect(tenDaysText, contains('הַמֶּֽלֶךְ הַקָּדוֹשׁ'));
    expect(tenDaysText, isNot(contains('הָאֵל הַקָּדוֹשׁ')));
  });

  testWidgets('the kedushah is closed until it is opened', (tester) async {
    await pumpApp(tester, now: weekday);
    await tester.tap(find.text('שחרית').first);
    await settle(tester);
    final title = find.text('קדושה (בחזרת הש״ץ)');
    final list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(title, 600, scrollable: list,
        maxScrolls: 200);
    await Scrollable.ensureVisible(tester.element(title), alignment: 0.3);
    await settle(tester);
    final text = find.textContaining('קָדוֹשׁ קָדוֹשׁ קָדוֹשׁ', findRichText: true);
    final before = text.evaluate().length;
    await shot(tester, 'kedushah_closed');
    await tester.tap(title);
    await settle(tester);
    expect(text, findsNWidgets(before + 1));
    await shot(tester, 'kedushah_open');
    expect(tester.takeException(), isNull);
  });
}
