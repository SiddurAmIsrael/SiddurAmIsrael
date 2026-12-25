import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim_dedication.dart';
import 'package:siddur_am_israel_chai/presentation/providers/calendar_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/reading_providers.dart';

import '../support/app_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  /// The blessing of healing at Mincha: in the silent prayer and in the
  /// reader's repetition.
  Future<(String silent, String repetition)> refuah(
    String nusach, {
    bool isOn = true,
    bool isForSelf = false,
  }) async {
    SharedPreferences.setMockInitialValues({'v1.settings.nusach': nusach});
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(
          await SharedPreferences.getInstance(),
        ),
        devDateTimeOverrideProvider.overrideWith(
          (ref) => DateTime(2026, 12, 23, 13),
        ),
      ],
    );
    addTearDown(container.dispose);
    final names = container.read(dedicationsProvider.notifier);
    for (final (name, kind) in [
      ('משה בן שרה', DedicationKind.refua),
      ('רחל בת לאה', DedicationKind.refua),
      ('דוד בן רבקה', DedicationKind.iluiNeshama),
    ]) {
      names.add(TehillimDedication(name: name, kind: kind));
    }
    container.read(prayForSickProvider.notifier).set(isOn);
    container.read(prayForOwnRecoveryProvider.notifier).set(isForSelf);
    final segments = await container.read(minchaProvider.future);
    String text({required bool isRepetition}) => segments
        .singleWhere(
          (s) =>
              s.id == 'amidah_refuah' &&
              (s.groupId == 'chazarat_hashatz') == isRepetition,
        )
        .resolvedText;
    return (text(isRepetition: false), text(isRepetition: true));
  }

  for (final nusach in ['ashkenaz', 'sfard', 'edot_mizrach']) {
    test('$nusach: the sick are named in the silent prayer only', () async {
      final (silent, repetition) = await refuah(nusach);
      expect(
        silent,
        contains('לַחוֹלָה רחל בת לאה, לַחוֹלֶה משה בן שרה, בְּתוֹךְ שְׁאָר'),
      );
      expect(silent, isNot(contains('דוד')));
      expect(silent, isNot(contains('{{')));
      expect(silent.trim(), endsWith('יִשְׂרָאֵל:'));
      expect(repetition, isNot(contains('משה')));
      expect(repetition, isNot(contains('{{')));
    });
  }

  test('nothing is added while it is off', () async {
    final (silent, _) = await refuah('ashkenaz', isOn: false);
    expect(silent, isNot(contains('יְהִי רָצוֹן')));
  });

  test("one's own recovery is prayed for in Edot HaMizrach", () async {
    const own = 'שֶׁתִּרְפָּאֵֽנִי';
    final (silent, repetition) = await refuah(
      'edot_mizrach',
      isOn: false,
      isForSelf: true,
    );
    expect(silent, contains(own));
    expect(repetition, isNot(contains(own)));
    expect((await refuah('sfard', isForSelf: true)).$1, isNot(contains(own)));
  });

  Future<void> openSetting(WidgetTester tester, String title) async {
    final row = find.widgetWithText(ListTile, title);
    await tester.scrollUntilVisible(
      row,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(row);
    await settle(tester);
    await tester.tap(row);
    await settle(tester);
  }

  testWidgets('settings: names of the sick and Shabbat times', (tester) async {
    await pumpApp(tester, now: DateTime(2026, 12, 25, 9));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(NavigationBar)),
    );
    await tester.tap(tab('הגדרות'));
    await settle(tester);

    await openSetting(tester, 'תפילה לחולים');
    await tester.enterText(find.byType(TextField), 'משה בן שרה');
    await tester.pump();
    await tester.tap(find.text('הוספת חולה'));
    await settle(tester);
    expect(find.text('משה בן שרה'), findsOneWidget);
    expect(container.read(prayForSickProvider), isTrue);
    await shot(tester, 'settings_sick');
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    await openSetting(tester, 'הדלקת נרות');
    await shot(tester, 'settings_candles');
    await tester.tap(find.text('30 דקות לפני השקיעה'));
    await settle(tester);
    expect(container.read(effectiveCityProvider).candleLightingMinutes, 30);

    await openSetting(tester, 'צאת השבת והבדלה');
    await tester.tap(find.textContaining('רבנו תם'));
    await settle(tester);
    await shot(tester, 'settings_shabbat');
    final shabbat = container.read(
      calendarDayProvider(DateTime(2026, 12, 26, 12)),
    );
    expect(shabbat.shabbatZmanim.single.note, 'רבינו תם');
    expect(tester.takeException(), isNull);
  });
}
