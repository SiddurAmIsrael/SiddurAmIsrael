import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_locale.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/theme/color_theme.dart';

import '../../support/app_harness.dart';

double _contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return x > y ? (x + .05) / (y + .05) : (y + .05) / (x + .05);
}

void main() {
  setUpAll(loadAppFonts);

  test('the default is the blue and white the app always had', () {
    expect(ColorTheme.byName('israel').light, AppColors.light);
    expect(ColorTheme.byName('israel').dark, AppColors.dark);
    expect(ColorTheme.byName('unknown'), ColorTheme.israel);
  });

  for (final theme in ColorTheme.values) {
    test('${theme.name}: the page is white by day', () {
      expect(theme.light.background, const Color(0xFFFFFFFF));
    });

    test('${theme.name}: everything written can be read', () {
      for (final c in [theme.light, theme.dark]) {
        for (final (ink, page) in [
          (c.prayerText, c.background),
          (c.textPrimary, c.background),
          (c.textPrimary, c.surface),
          (c.textSecondary, c.background),
          (c.textSecondary, c.surface),
          (c.rubric, c.background),
          (c.primary, c.background),
          (c.primary, c.surface),
          (c.onPrimary, c.primary),
          (c.seasonal, c.background),
          (c.seasonal, c.seasonalSurface),
        ]) {
          expect(_contrast(ink, page), greaterThanOrEqualTo(4.5),
              reason: '$ink on $page');
        }
      }
    });
  }

  test('every set has a name in every language', () {
    for (final language in AppLanguage.values) {
      final s = AppStrings(language);
      final names = {for (final t in ColorTheme.values) s.t('colors_${t.name}')};
      expect(names, hasLength(ColorTheme.values.length));
      expect(names.where((n) => n.startsWith('colors_')), isEmpty);
    }
  });

  testWidgets('a set is chosen in the settings and kept', (tester) async {
    await pumpApp(tester, now: DateTime(2026, 12, 24, 13));
    await tester.tap(find.byType(NavigationDestination).last);
    await settle(tester);
    final tile = find.widgetWithText(ListTile, 'ערכת צבעים');
    await tester.dragUntilVisible(
        tile, find.byType(ListView).hitTestable(), const Offset(0, -200));
    await settle(tester);
    await shot(tester, 'themes_1_settings');
    await tester.tap(tile);
    await settle(tester);
    await shot(tester, 'themes_2_choice');

    await tester.tap(find.text('בית״ר ירושלים'));
    await settle(tester);
    await shot(tester, 'themes_3_beitar');
    final colors = Theme.of(tester.element(find.text('בית״ר ירושלים')))
        .extension<AppColors>()!;
    expect(colors.primary, ColorTheme.beitarJerusalem.light.primary);
    expect(
      (await SharedPreferences.getInstance())
          .getString('v1.settings.color_theme'),
      'beitarJerusalem',
    );
    await tester.tap(find.byType(BackButton).last);
    await settle(tester);
    await shot(tester, 'themes_4_settings_beitar');
  });

  testWidgets('the choice fits a small phone with large text, by night',
      (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(
      tester,
      now: DateTime(2026, 12, 24, 19),
      size: const Size(320, 568),
      settings: {
        'v1.settings.theme_mode': 'dark',
        'v1.settings.color_theme': 'kinneret',
      },
    );
    await tester.tap(find.byType(NavigationDestination).last);
    await settle(tester);
    final tile = find.widgetWithText(ListTile, 'ערכת צבעים');
    await tester.dragUntilVisible(
        tile, find.byType(ListView).hitTestable(), const Offset(0, -150));
    await settle(tester);
    await tester.tap(tile);
    await settle(tester);
    await shot(tester, 'themes_5_small_dark');
    expect(tester.takeException(), isNull);
  });
}
