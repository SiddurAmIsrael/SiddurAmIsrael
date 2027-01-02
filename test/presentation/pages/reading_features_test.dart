import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:siddur_am_israel_chai/domain/entities/havdalah_time.dart';
import 'package:siddur_am_israel_chai/domain/entities/user_context.dart';
import 'package:siddur_am_israel_chai/domain/entities/widget_content.dart';
import 'package:siddur_am_israel_chai/presentation/constants/app_config.dart';
import 'package:siddur_am_israel_chai/presentation/pages/prayers/prayer_screen.dart';
import 'package:siddur_am_israel_chai/presentation/providers/calendar_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/reading_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/day_timeline_view.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/menu_tile.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/prayer_text_widget.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/today_card.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../../support/app_harness.dart';

class _RecordingLauncher extends UrlLauncherPlatform
    with MockPlatformInterfaceMixin {
  _RecordingLauncher(this.onLaunch);

  final void Function(String url) onLaunch;

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    onLaunch(url);
    return true;
  }
}

void main() {
  setUpAll(loadAppFonts);

  final thursday = DateTime(2026, 12, 24, 13, 20);
  final roshChodesh = DateTime(2027, 2, 8, 9); // 1 Adar I

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(NavigationBar, skipOffstage: false)));

  Future<void> openTile(WidgetTester tester, String title) async {
    final tile = find.widgetWithText(MenuTile, title);
    await scrollTo(tester, tile);
    await tester.tap(tile);
    await settle(tester);
  }

  group('blessings', () {
    for (final nusach in ['ashkenaz', 'sfard', 'edot_mizrach', 'chabad']) {
      testWidgets('$nusach: every entry opens with text', (tester) async {
        await pumpApp(tester,
            now: thursday, settings: {'v1.settings.nusach': nusach});
        await tester.tap(tab('ברכות'));
        await settle(tester);
        for (final title in [
          'בורא נפשות',
          'קריאת שמע על המיטה',
          'תיקון חצות',
          'ברכת הלבנה',
          'הפרשת חלה',
          'הדלקת נרות',
          'ליל שבת וקידוש',
          'קידוש יום שבת',
          'הבדלה',
          'עירוב תבשילין',
          'ליל יום טוב וקידוש',
          'קידוש יום טוב ביום',
          'לישב בסוכה',
          'ברקים ורעמים',
          'ברכת הגומל',
          'שבע ברכות',
        ]) {
          await openTile(tester, title);
          expect(find.byType(PrayerTextWidget), findsWidgets, reason: title);
          expect(find.textContaining('שגיאה'), findsNothing, reason: title);
          expect(tester.takeException(), isNull, reason: title);
          await shot(tester, 'home_${nusach}_$title');
          await tester.tap(find.byType(BackButton));
          await settle(tester);
        }
      });
    }
  });

  testWidgets('a wedding meal turns on the zimmun of ten', (tester) async {
    await pumpApp(tester, now: thursday);
    await tester.tap(tab('ברכות'));
    await settle(tester);
    await openTile(tester, 'ברכת המזון');
    expect(containerOf(tester).read(zimmunProvider), Zimmun.individual);
    await shot(tester, 'bhm_individual');
    // The choices stand by the zimmun, after the psalm.
    final segments = await containerOf(
      tester,
    ).read(birkatHamazonProvider.future);
    final ids = [for (final s in segments) s.id];
    expect(
      ids.indexOf('inline_toggle_meal_type'),
      ids.indexOf('bhm_em_lamnatzeach') + 1,
    );
    final wedding = find.text('שבע ברכות').first;
    await Scrollable.ensureVisible(tester.element(wedding), alignment: 0.4);
    await settle(tester);
    await tester.tap(wedding);
    await settle(tester);
    expect(containerOf(tester).read(zimmunProvider), Zimmun.ten);
    await shot(tester, 'bhm_sheva');
    final three = find.text('זימון בשלושה');
    await Scrollable.ensureVisible(tester.element(three), alignment: 0.5);
    await settle(tester);
    await tester.tap(three);
    await settle(tester);
    expect(containerOf(tester).read(zimmunProvider), Zimmun.three);
    await shot(tester, 'bhm_sheva_three');
  });

  testWidgets("today's additions are named at the top and marked in the text",
      (tester) async {
    await pumpApp(tester, now: roshChodesh);
    final card = find.descendant(
        of: find.byType(TodayCard), matching: find.byType(RichText));
    final text = tester.widget<RichText>(card).text.toPlainText();
    expect(text, startsWith('היום בתפילה: '));
    expect(text, contains('אין אומרים תחנון (ראש חודש)'));
    expect(text, contains('יעלה ויבוא'));
    expect(text, contains('חצי הלל'));
    expect(text, contains('מוסף'));
    expect(text, isNot(contains('עשרת ימי תשובה')));
    await shot(tester, 'today_rc');
  });

  for (final (now, reason) in [
    (DateTime(2026, 12, 25, 13), 'ערב שבת'),
    (DateTime(2027, 4, 7, 13, 30), 'ערב ראש חודש'),
  ]) {
    testWidgets('Mincha says why it has no Tachanun: $reason', (tester) async {
      await pumpApp(tester, now: now);
      final card = find.descendant(
          of: find.byType(TodayCard), matching: find.byType(RichText));
      expect(tester.widget<RichText>(card).text.toPlainText(),
          contains('אין אומרים תחנון ($reason)'));
      await shot(tester, 'today_${now.month}');
    });
  }

  testWidgets('an ordinary day has no line about today', (tester) async {
    await pumpApp(tester, now: DateTime(2026, 12, 23, 13));
    expect(
        find.descendant(
            of: find.byType(TodayCard), matching: find.byType(RichText)),
        findsNothing);
  });

  testWidgets('a prayer continues where it was left', (tester) async {
    await pumpApp(tester, now: thursday);
    final view = find.descendant(
        of: find.byType(PrayerScreen), matching: find.byType(CustomScrollView));
    expect(find.textContaining('עצרת ב'), findsNothing);
    await tester.drag(view, const Offset(0, -4000));
    await settle(tester);
    final controller = tester.widget<CustomScrollView>(view).controller!;
    final left = controller.offset;
    expect(left, greaterThan(1000));

    // Leave and come back.
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await tester.tap(find.text('מנחה').last);
    await settle(tester);
    final resume = find.textContaining('עצרת ב');
    expect(resume, findsOneWidget);
    await shot(tester, 'resume');
    await tester.tap(resume);
    await settle(tester);
    expect(tester.widget<CustomScrollView>(view).controller!.offset,
        closeTo(left, 2));
    expect(resume, findsNothing);
  });

  testWidgets('tehillim: mark a chapter, see it on the grid, undo',
      (tester) async {
    await pumpApp(tester, now: thursday);
    await tester.tap(tab('תהילים'));
    await settle(tester);
    await shot(tester, 'tehillim_new');
    final grid = find.text('כ׳');
    await scrollTo(tester, grid);
    await tester.tap(grid);
    await settle(tester);
    await tester.ensureVisible(find.text('סימון כנקרא'));
    await settle(tester);
    await tester.tap(find.text('סימון כנקרא'));
    await settle(tester);
    expect(containerOf(tester).read(tehillimProgressProvider).read, {20});
    expect(find.text('נקרא'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    final cell = tester.widget<Material>(
        find.ancestor(of: grid, matching: find.byType(Material)).first);
    expect(cell.color, AppColors.light.primary);
    await shot(tester, 'tehillim_grid');
    await tester.drag(
        find.byType(CustomScrollView).hitTestable(), const Offset(0, 300));
    await settle(tester);
    expect(find.text('נקראו 1 מתוך 150 פרקים'), findsOneWidget);
  });

  testWidgets('tehillim: finishing the last chapter completes the book',
      (tester) async {
    await pumpApp(tester, now: thursday, settings: {
      'v1.reading.tehillim_progress': jsonEncode({
        'read': [for (var c = 1; c <= 150; c++) if (c != 23) c],
        'completed': 0,
      }),
      'v1.reading.tehillim_bookmark': jsonEncode({
        'title': 'תהילים',
        'index': 0,
        'passages': [
          [23, 1, null],
        ],
      }),
    });
    await tester.tap(tab('תהילים'));
    await settle(tester);
    await tester.tap(find.text('המשך קריאה'));
    await settle(tester);
    await tester.ensureVisible(find.text('סימון כנקרא'));
    await settle(tester);
    await tester.tap(find.text('סימון כנקרא'));
    await settle(tester);
    expect(find.text('סיימת את ספר תהילים'), findsOneWidget);
    await shot(tester, 'tehillim_finished');
    final progress = containerOf(tester).read(tehillimProgressProvider);
    expect((progress.completed, progress.read.length), (1, 0));
    // Read to the end: nothing left to continue.
    expect(containerOf(tester).read(tehillimBookmarkProvider), isNull);
  });

  testWidgets('tehillim: the bookmark follows and reopens at its psalm',
      (tester) async {
    await pumpApp(tester, now: thursday);
    await tester.tap(tab('תהילים'));
    await settle(tester);
    await tester.tap(find.text('י״ד טבת'));
    await settle(tester);
    await tester.drag(
        find.byType(CustomScrollView).hitTestable(), const Offset(0, -3500));
    await settle(tester);
    final bookmark = containerOf(tester).read(tehillimBookmarkProvider)!;
    expect(bookmark.index, greaterThan(0));
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await tester.tap(find.text('המשך קריאה'));
    await settle(tester);
    await shot(tester, 'tehillim_resumed');
    final reopened = containerOf(tester).read(tehillimBookmarkProvider)!;
    expect(reopened.index, bookmark.index);
    // The bookmarked psalm opens the screen; earlier ones stay above it.
    await tester.drag(
        find.byType(CustomScrollView).hitTestable(), const Offset(0, 600));
    await settle(tester);
    expect(containerOf(tester).read(tehillimBookmarkProvider)!.index,
        lessThan(bookmark.index));
    expect(tester.takeException(), isNull);
  });

  testWidgets('tehillim by name opens the psalms and keeps the name',
      (tester) async {
    await pumpApp(tester, now: thursday);
    await tester.tap(tab('תהילים'));
    await settle(tester);
    await openTile(tester, 'תהילים לפי שם');
    final open = find.widgetWithText(FilledButton, 'פתיחת הפרקים');
    expect(tester.widget<FilledButton>(open).onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'משה בן שרה');
    await tester.pump();
    await tester.tap(open);
    await settle(tester);
    expect(find.text('פרק קי״ט'), findsOneWidget);
    expect(find.text('מ'), findsWidgets);
    expect(find.text('פרק כ׳'), findsNothing);
    await shot(tester, 'tehillim_name_closed');

    // The customary psalms open above the letters, and close again.
    final more = find.textContaining('36 פרקים');
    await tester.tap(more);
    await settle(tester);
    expect(find.text('פרק כ׳'), findsOneWidget);
    expect(
      containerOf(tester).read(tehillimBookmarkProvider)!.portion.passages,
      hasLength(36 + 8),
    );
    await shot(tester, 'tehillim_name_open');
    await tester.tap(more);
    await settle(tester);
    expect(find.text('פרק כ׳'), findsNothing);
    expect(find.text('פרק קי״ט'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.widgetWithText(MenuTile, 'משה בן שרה'), findsOneWidget);
    await shot(tester, 'tehillim_names');
    await tester.tap(find.byTooltip('הסרה'));
    await settle(tester);
    expect(find.widgetWithText(MenuTile, 'משה בן שרה'), findsNothing);
  });

  testWidgets('tikkun haklali has its prayers around the psalms',
      (tester) async {
    await pumpApp(tester, now: thursday);
    await tester.tap(tab('תהילים'));
    await settle(tester);
    await openTile(tester, 'תיקון הכללי');
    expect(find.byType(PrayerTextWidget), findsWidgets);
    await shot(tester, 'tikkun');
    expect(tester.takeException(), isNull);
  });

  testWidgets('automatic scrolling is off until enabled in the settings',
      (tester) async {
    await pumpApp(tester, now: thursday);
    expect(find.byTooltip('הפעלת גלילה'), findsNothing);
  });

  group('automatic scrolling', () {
    double offset(WidgetTester tester) => tester
        .widget<CustomScrollView>(find.descendant(
            of: find.byType(PrayerScreen),
            matching: find.byType(CustomScrollView)))
        .controller!
        .offset;

    Future<void> start(WidgetTester tester) async {
      await pumpApp(tester,
          now: thursday, settings: {'v1.settings.auto_scroll': true});
      await tester.tap(find.byTooltip('הפעלת גלילה'));
      await tester.pump();
    }

    testWidgets('moves at a steady pace and goes faster on request',
        (tester) async {
      await start(tester);
      await tester.pump(const Duration(seconds: 1));
      final from = offset(tester);
      await tester.pump(const Duration(seconds: 10));
      final slow = offset(tester) - from;
      expect(slow, closeTo(160, 5)); // level 3
      await shot(tester, 'auto_scroll');

      await tester.tap(find.byTooltip('מהר יותר'));
      await tester.pump();
      final then = offset(tester);
      await tester.pump(const Duration(seconds: 10));
      expect(offset(tester) - then, closeTo(200, 5)); // level 4
      expect(containerOf(tester).read(autoScrollSpeedProvider), 4);
      await tester.tap(find.byTooltip('עצירת גלילה'));
      await settle(tester);
      final stopped = offset(tester);
      await tester.pump(const Duration(seconds: 5));
      expect(offset(tester), stopped);
    });

    testWidgets('touching the text stops it', (tester) async {
      await start(tester);
      await tester.pump(const Duration(seconds: 2));
      await tester.drag(
          find.byType(PrayerScreen), const Offset(0, -100));
      await settle(tester);
      expect(find.byTooltip('הפעלת גלילה'), findsOneWidget);
      final stopped = offset(tester);
      await tester.pump(const Duration(seconds: 5));
      expect(offset(tester), stopped);
    });

    testWidgets('leaving the prayer stops it', (tester) async {
      await start(tester);
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(tab('לוח'));
      await settle(tester);
      await tester.tap(tab('תפילות'));
      await settle(tester);
      expect(find.byTooltip('הפעלת גלילה'), findsOneWidget);
    });
  });

  testWidgets('the screen is kept on, unless turned off in the settings',
      (tester) async {
    await pumpApp(tester, now: thursday);
    expect(screenAwake.isOn, isTrue);
    containerOf(tester).read(keepScreenOnProvider.notifier).set(false);
    await tester.pump();
    expect(screenAwake.isOn, isFalse);
  });

  group('reminders', () {
    Future<void> openReminders(WidgetTester tester) async {
      await pumpApp(tester, now: thursday);
      await openSettings(tester, 'תזכורות');
    }

    testWidgets('turning one on schedules it, turning it off clears it',
        (tester) async {
      await openReminders(tester);
      expect(notifications.notices, isEmpty);
      final row = find.widgetWithText(SwitchListTile, 'הדלקת נרות');
      await tester.tap(row);
      await settle(tester);
      expect(notifications.notices.first.title, 'הדלקת נרות');
      expect(notifications.notices.first.at.day, 25);
      expect(notifications.notices.first.body, 'הדלקת נרות ב־16:01');
      final before = notifications.notices.first.at;
      await tester.tap(find.text('60 דק׳'));
      await settle(tester);
      expect(before.difference(notifications.notices.first.at).inMinutes, 30);
      await shot(tester, 'reminders');
      await tester.tap(row);
      await settle(tester);
      expect(notifications.notices, isEmpty);
    });

    testWidgets('a blocked device leaves it off and says so', (tester) async {
      await openReminders(tester);
      notifications.isAllowed = false;
      final row = find.widgetWithText(SwitchListTile, 'תפילת מנחה');
      await tester.tap(row);
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.widget<SwitchListTile>(row).value, isFalse);
      expect(find.textContaining('ההתראות חסומות'), findsOneWidget);
    });
  });

  testWidgets('a widget opens the screen it belongs to', (tester) async {
    await pumpApp(tester, now: thursday);
    int shown() =>
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;
    homeWidget.tapped.add(WidgetTarget.calendar);
    await settle(tester);
    expect(shown(), 3);
    homeWidget.tapped.add(WidgetTarget.zmanim);
    await settle(tester);
    expect(shown(), 0);
    expect(find.byType(DayTimelineView), findsOneWidget);
    expect(find.byType(PrayerScreen), findsNothing);
  });

  testWidgets('without a mail app the address is copied', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    await pumpApp(tester, now: thursday, size: const Size(390, 2900));
    await openSettings(tester, 'קשר ומידע');
    await tester.tap(find.text('שליחת הערות, תיקונים והצעות'));
    await settle(tester);
    expect(copied, AppConfig.contactEmail);
    expect(find.textContaining('הכתובת הועתקה'), findsOneWidget);
  });

  testWidgets('the message names the version and the nusach', (tester) async {
    Uri? opened;
    UrlLauncherPlatform.instance = _RecordingLauncher((url) {
      opened = Uri.parse(url);
    });
    PackageInfo.setMockInitialValues(
      appName: 'Siddur',
      packageName: 'app',
      version: '1.1.0',
      buildNumber: '35',
      buildSignature: '',
    );
    await pumpApp(tester, now: thursday, size: const Size(390, 2900), settings: {
      'v1.settings.nusach': 'ashkenaz',
    });
    await openSettings(tester, 'קשר ומידע');
    await tester.tap(find.text('שליחת הערות, תיקונים והצעות'));
    await settle(tester);
    expect(opened!.path, AppConfig.contactEmail);
    expect(Uri.decodeComponent(opened!.query),
        'subject=הערה על סידור עם ישראל · גרסה 1.1.0 (35) · נוסח אשכנז');
  });

  test('the message to us has a readable subject', () {
    final uri = AppConfig.contactUri('הערה על סידור');
    expect(uri.toString(), startsWith('mailto:admin@sidduramisrael.com?'));
    expect(uri.toString(), isNot(contains('+')));
    expect(Uri.decodeComponent(uri.query), 'subject=הערה על סידור');
  });

  testWidgets('abroad, the settings say that nightfall is the minimum',
      (tester) async {
    await pumpApp(tester, now: thursday, size: const Size(390, 2900), settings: {
      'v1.settings.location_city': 'london',
    });
    await openSettings(tester, 'מקום וזמנים');
    const remark = 'בחו״ל, לא לפני צאת הכוכבים';
    expect(find.textContaining(remark), findsNothing);
    containerOf(tester)
        .read(havdalahTimeProvider.notifier)
        .set(HavdalahTime.minutes42);
    await settle(tester);
    expect(find.textContaining(remark), findsOneWidget);
    await shot(tester, 'settings_abroad');
  });

  testWidgets('the day of Purim is chosen beside the city', (tester) async {
    await pumpApp(tester, now: thursday, size: const Size(390, 1900));
    await openSettings(tester, 'מקום וזמנים');
    await shot(tester, 'settings_all');
    await tester.tap(find.widgetWithText(ListTile, 'פורים'));
    await settle(tester);
    await tester.tap(find.text('ט״ו אדר (מוקפין — ירושלים)'));
    await settle(tester);
    expect(containerOf(tester).read(purimDateProvider), PurimDate.fifteenth);
    expect(find.text('ט״ו אדר (מוקפין — ירושלים)'), findsOneWidget);
  });

  group('paging runs right to left in every language', () {
    for (final (language, calendar, tehillim, previous, next) in [
      ('he', 'לוח', 'תהילים', 'הפרק הקודם', 'הפרק הבא'),
      ('en', 'Calendar', 'Tehillim', 'Previous chapter', 'Next chapter'),
    ]) {
      testWidgets(language, (tester) async {
        await pumpApp(tester,
            now: thursday, settings: {'v1.settings.app_language': language});

        /// [back] is on the right and points right; [forward] is opposite.
        void expectRtl(String back, String forward) {
          final right = find.byTooltip(back);
          final left = find.byTooltip(forward);
          expect(tester.getCenter(right).dx,
              greaterThan(tester.getCenter(left).dx));
          for (final (button, icons) in [
            (right, [Icons.chevron_left, Icons.arrow_back]),
            (left, [Icons.chevron_right, Icons.arrow_forward]),
          ]) {
            final icon =
                find.descendant(of: button, matching: find.byType(Icon));
            expect(icons, contains(tester.widget<Icon>(icon).icon));
            // These icons mirror, so in RTL each points outwards.
            expect(Directionality.of(tester.element(icon)), TextDirection.rtl);
          }
        }

        await tester.tap(tab(calendar));
        await settle(tester);
        expectRtl('החודש הקודם', 'החודש הבא');
        final anchor = containerOf(tester).read(calendarAnchorProvider);
        await tester.tap(find.byTooltip('החודש הבא'));
        await settle(tester);
        expect(
            containerOf(tester).read(calendarAnchorProvider).isAfter(anchor),
            isTrue);
        await shot(tester, 'calendar_$language');

        await tester.tap(tab(tehillim));
        await settle(tester);
        await scrollTo(tester, find.text('כ׳'));
        await tester.tap(find.text('כ׳'));
        await settle(tester);
        expectRtl(previous, next);
      });
    }
  });

  testWidgets('the home-screen widget gets the coming zmanim', (tester) async {
    await pumpApp(tester, now: thursday);
    expect(homeWidget.content!.zmanim.first.label, 'שקיעת החמה');
    expect(homeWidget.content!.place, 'ירושלים');
  });

  testWidgets('dark mode covers every tab', (tester) async {
    await pumpApp(tester,
        now: roshChodesh, settings: {'v1.settings.theme_mode': 'dark'});
    await shot(tester, 'dark_reader');
    expect(
      Theme.of(tester.element(find.byType(PrayerScreen))).brightness,
      Brightness.dark,
    );
    for (final (label, name) in [
      ('תפילות', 'home'),
      ('ברכות', 'berachot'),
      ('תהילים', 'tehillim'),
      ('לוח', 'calendar'),
      ('הגדרות', 'settings'),
    ]) {
      await tester.tap(tab(label));
      await settle(tester);
      await shot(tester, 'dark_$name');
    }
    expect(tester.takeException(), isNull);
  });
}
