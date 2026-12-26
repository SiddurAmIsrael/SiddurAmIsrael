import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siddur_am_israel_chai/domain/entities/prayer_search.dart';
import 'package:siddur_am_israel_chai/domain/services/prayer_search.dart';
import 'package:siddur_am_israel_chai/presentation/pages/search/passage_screen.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/search_providers.dart';

import '../support/app_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  final weekday = DateTime(2026, 12, 23, 9);
  final roshChodesh = DateTime(2027, 2, 8, 9);

  Future<PrayerSearch> searchOf(
    String nusach,
    DateTime now, {
    bool isMinyan = true,
  }) async {
    SharedPreferences.setMockInitialValues({'v1.settings.nusach': nusach});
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
    return container.read(prayerSearchProvider.future);
  }

  PassageHit hit(SearchHits hits, String prayer, String segment) =>
      hits.passages.singleWhere(
        (h) => h.passage.prayerId == prayer && h.passage.segmentId == segment,
      );

  for (final nusach in ['ashkenaz', 'sfard', 'edot_mizrach', 'chabad']) {
    test('$nusach: words are found where they are said today', () async {
      final hits = (await searchOf(nusach, weekday)).find('מודים אנחנו');
      for (final prayer in ['shacharit', 'mincha', 'maariv']) {
        final modim = hit(hits, prayer, 'amidah_modim');
        expect(modim.passage.absence, isNull);
        expect(modim.passage.place!.segmentId, 'amidah_modim');
        expect(modim.passage.title, 'מודים');
        expect(modim.passage.section, 'עמידה');
      }
      expect(
        hit(hits, 'shacharit', 'modim_derabanan').passage.absence,
        isNull,
      );
      expect(
        hits.passages.where(
          (h) =>
              h.passage.prayerId == 'maariv' &&
              h.passage.segmentId == 'modim_derabanan',
        ),
        isEmpty,
      );
    });

    test('$nusach: what is not said today is found with the reason', () async {
      final search = await searchOf(nusach, weekday, isMinyan: false);
      expect(
        hit(search.find('יעלה ויבוא'), 'mincha', 'amidah_retzeh')
            .passage
            .absence,
        PassageAbsence.notToday,
      );
      expect(
        hit(search.find('קדוש קדוש קדוש'), 'mincha', 'kedushah')
            .passage
            .absence,
        PassageAbsence.withMinyan,
      );
      final zimmun = search
          .find('ברוך שאכלנו')
          .passages
          .firstWhere((h) => h.passage.prayerId == 'birkat_hamazon');
      expect(zimmun.passage.absence, PassageAbsence.byChoice);
      expect(zimmun.passage.fullText, contains('שֶׁאָכַֽלְנוּ'));
    });

    test('$nusach: on Rosh Chodesh the additions are in their place', () async {
      final search = await searchOf(nusach, roshChodesh);
      expect(
        hit(search.find('יעלה ויבוא'), 'shacharit', 'amidah_retzeh')
            .passage
            .absence,
        isNull,
      );
      final musaf = hit(search.find('מודים אנחנו'), 'musaf', 'amidah_modim');
      expect(musaf.passage.place!.occurrence, 1);
    });

    test('$nusach: everything said today is found in its place', () async {
      for (final day in [weekday, roshChodesh]) {
        final search = await searchOf(nusach, day);
        final absentAll = search.passages.where((p) => p.place == null);
        // Whatever has no place has a reason, and a text to show.
        for (final p in absentAll) {
          expect(p.absence, isNotNull, reason: '${p.prayerId}/${p.segmentId}');
          expect(p.fullText.trim(), isNotEmpty, reason: p.segmentId);
          expect(p.fullText, isNot(contains('{{')), reason: p.segmentId);
        }
        for (final p in search.passages) {
          expect(p.title, isNotEmpty, reason: p.segmentId);
          expect(p.title, isNot(contains('_')), reason: p.segmentId);
        }
        // The first blessings are said every day.
        expect(
          search.passages
              .where((p) => p.segmentId == 'amidah_avot' && p.place != null)
              .map((p) => p.prayerId)
              .toSet(),
          containsAll(['shacharit', 'mincha', 'maariv']),
        );
      }
    });
  }

  test('what is called exactly by the words comes first', () async {
    final hits = (await searchOf('ashkenaz', weekday)).find('מודים');
    expect(hits.passages.take(3).map((h) => h.passage.title).toSet(), {
      'מודים',
    });
  });

  test('a psalm is found by its number and by its words', () async {
    final search = await searchOf('ashkenaz', weekday);
    for (final typed in ['כג', 'כ״ג', '23', 'תהילים כ״ג', 'פרק כג']) {
      final hits = search.find(typed);
      expect(hits.isChapter, isTrue, reason: typed);
      expect(hits.psalms.first.chapter, 23, reason: typed);
      expect(hits.psalms.first.verse, 1);
    }
    expect(search.find('151').isChapter, isFalse);
    final words = search.find('רועי לא אחסר');
    expect(words.psalms.single.chapter, 23);
    expect(words.psalms.single.verse, 1);
    expect(search.find('א').passages, isEmpty);
  });

  Finder field() => find.byType(TextField);

  Future<void> openSearch(WidgetTester tester) async {
    await tester.tap(tab('תפילות'));
    await settle(tester);
    await tester.tap(find.byTooltip('חיפוש'));
    await settle(tester);
  }

  testWidgets('search opens the prayer at the words', (tester) async {
    await pumpApp(tester, now: weekday);
    await openSearch(tester);
    await shot(tester, 'search_start');

    await tester.tap(find.text('מודים'));
    await settle(tester);
    expect(find.text('קטעים בתפילות'), findsOneWidget);
    await shot(tester, 'search_modim');
    await tester.tap(find.text('שחרית · עמידה').first);
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 500));
    await shot(tester, 'search_opened');
    final modim = find.textContaining('מוֹדִים', findRichText: true);
    final onScreen = modim
        .evaluate()
        .map((e) => tester.getRect(find.byElementPredicate((x) => x == e)))
        .where((r) => r.bottom > 150 && r.top < 700);
    expect(onScreen, isNotEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a passage not said today is shown by itself', (tester) async {
    await pumpApp(tester, now: weekday);
    await openSearch(tester);
    await tester.enterText(field(), 'יעלה ויבוא');
    await settle(tester);
    expect(
      find.textContaining('לא נאמר היום', findRichText: true),
      findsWidgets,
    );
    await shot(tester, 'search_absent');
    await tester.tap(
      find.textContaining('לא נאמר היום', findRichText: true).first,
    );
    await settle(tester);
    expect(find.byType(PassageScreen), findsOneWidget);
    expect(
      find.textContaining('יַעֲלֶה', findRichText: true),
      findsWidgets,
    );
    await shot(tester, 'search_absent_open');
  });

  testWidgets('names, psalms, and nothing found', (tester) async {
    await pumpApp(tester, now: weekday);
    await openSearch(tester);
    await tester.enterText(field(), 'קידוש');
    await settle(tester);
    expect(find.text('תפילות וברכות'), findsOneWidget);
    await shot(tester, 'search_kiddush');
    await tester.enterText(field(), 'כג');
    await settle(tester);
    await shot(tester, 'search_psalm');
    await tester.tap(find.text('פרק כ״ג').first);
    await settle(tester);
    expect(find.textContaining('רֹעִי', findRichText: true), findsWidgets);
    await tester.tap(find.byType(BackButton).last);
    await settle(tester);
    await tester.enterText(field(), 'בלגןןן');
    await settle(tester);
    expect(find.text('לא נמצאו תוצאות'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a passage inside an accordion is opened', (tester) async {
    await pumpApp(tester, now: weekday);
    await openSearch(tester);
    await tester.enterText(field(), 'אלהי כל בשר יוצרנו');
    await settle(tester);
    await tester.tap(find.text('מודים דרבנן').first);
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 500));
    await shot(tester, 'search_accordion');
    expect(
      find.textContaining('יוֹצֵר בְּרֵאשִׁית', findRichText: true).hitTestable(),
      findsWidgets,
    );
  });

  testWidgets('the search fits a small phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester, now: weekday, size: const Size(320, 568));
    await openSearch(tester);
    await tester.enterText(field(), 'שלום');
    await settle(tester);
    await shot(tester, 'search_small');
    expect(tester.takeException(), isNull);
  });
}
