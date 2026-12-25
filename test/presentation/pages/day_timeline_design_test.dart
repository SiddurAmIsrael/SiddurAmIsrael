import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/presentation/pages/prayers/prayer_menu_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/prayers/prayer_screen.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/prayer_text_widget.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/section_stepper.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/sun_arc.dart';

import '../../support/app_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  final thursday = DateTime(2026, 12, 24, 13, 20);

  testWidgets('home shows the day with Mincha as the current prayer', (
    tester,
  ) async {
    await pumpApp(tester, now: thursday);
    await tester.tap(tab('תפילות')); // from the reader back to the timeline
    await settle(tester);

    expect(find.byType(PrayerMenuScreen), findsOneWidget);
    expect(find.text('עכשיו'), findsOneWidget);
    expect(find.textContaining('עד שקיעת החמה'), findsOneWidget);
    expect(find.text('הנץ החמה'), findsOneWidget);
    expect(find.text('הדלקת נרות'), findsNothing);
    final card = tester.widget<Material>(
      find
          .ancestor(of: find.text('עכשיו'), matching: find.byType(Material))
          .first,
    );
    expect(card.color, AppColors.light.primary);
    await shot(tester, 'home');

    await tester.tap(find.text('ערבית'));
    await settle(tester);
    expect(find.widgetWithText(SliverAppBar, 'ערבית'), findsOneWidget);
  });

  testWidgets('home fits a small phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester, now: thursday, size: const Size(320, 568));
    await shot(tester, 'reader_small');
    await tester.tap(tab('תפילות'));
    await settle(tester);
    await shot(tester, 'home_small');
    await tester.tap(tab('תהילים'));
    await settle(tester);
    await shot(tester, 'tehillim_small');
    await tester.tap(tab('תפילות'));
    await settle(tester);
    expect(tester.getRect(find.text('שחרית')).height, greaterThan(24 * 1.5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping a section lands it right below the header', (
    tester,
  ) async {
    await pumpApp(tester, now: thursday);
    await shot(tester, 'reader');

    await tester.tap(
      find.descendant(
        of: find.byType(SectionStepper),
        matching: find.text('עמידה'),
      ),
    );
    await settle(tester);
    await shot(tester, 'reader_amidah');

    final amidah = find.byWidgetPredicate(
      (w) => w is PrayerTextWidget && w.segment.id == 'amidah_intro',
    );
    final headerBottom = tester.getBottomLeft(find.byType(SectionStepper)).dy;
    expect(tester.getTopLeft(amidah).dy, closeTo(headerBottom, 1.5));

    final step = tester.widget<Text>(
      find.descendant(
        of: find.byType(SectionStepper),
        matching: find.text('עמידה'),
      ),
    );
    expect(step.style!.fontWeight, FontWeight.w800);
  });

  testWidgets('no control overlaps the prayer text', (tester) async {
    await pumpApp(tester, now: thursday);
    expect(find.byType(PrayerTextWidget), findsWidgets);
    final page = tester.getRect(find.byType(PrayerScreen));
    final text = tester.getRect(find.byType(CustomScrollView));
    final plus = tester.getRect(find.byTooltip('הגדלת גופן'));
    expect(page.contains(plus.center), isTrue);
    expect(text.overlaps(plus), isFalse);
  });

  testWidgets('text size buttons change the text and stop at the limit', (
    tester,
  ) async {
    await pumpApp(tester, now: thursday);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(PrayerScreen)),
    );
    for (var i = 0; i < 12; i++) {
      await tester.tap(find.byTooltip('הגדלת גופן'));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(container.read(fontSizeFactorProvider), closeTo(1.6, 0.001));
  });

  testWidgets('calendar shows the sun arc and the day', (tester) async {
    await pumpApp(tester, now: thursday);
    await tester.tap(tab('לוח'));
    await settle(tester);
    expect(find.byType(SunArc), findsOneWidget);
    expect(find.textContaining('זמני היום ב'), findsOneWidget);
    await shot(tester, 'calendar');
  });

  testWidgets('tehillim opens today, a chapter, and its neighbours', (
    tester,
  ) async {
    await pumpApp(tester, now: thursday); // 14 Tevet
    await tester.tap(tab('תהילים'));
    await settle(tester);
    expect(find.text('פרקים ע״ב–ע״ו'), findsOneWidget); // day 14
    expect(find.text('פרקים צ׳–ק״ו'), findsOneWidget); // Thursday
    await shot(tester, 'tehillim');

    await tester.tap(find.text('י״ד טבת'));
    await settle(tester);
    expect(find.text('פרק ע״ב'), findsOneWidget);
    await shot(tester, 'tehillim_day');
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    await scrollTo(tester, find.text('כ׳'));
    await tester.tap(find.text('כ׳'));
    await settle(tester);
    expect(find.text('פרק כ׳'), findsOneWidget);
    await shot(tester, 'tehillim_chapter');
    await tester.tap(find.byTooltip('הפרק הבא'));
    await settle(tester);
    expect(find.text('פרק כ״א'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('blessings and settings render on the new theme', (tester) async {
    await pumpApp(tester, now: thursday);
    await tester.tap(tab('ברכות'));
    await settle(tester);
    await shot(tester, 'berachot');
    await tester.tap(tab('הגדרות'));
    await settle(tester);
    await shot(tester, 'settings');
    expect(tester.takeException(), isNull);
  });
}
