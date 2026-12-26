import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siddur_am_israel_chai/domain/entities/widget_content.dart';

import '../support/app_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  final now = DateTime(2027, 1, 12, 13);
  final known = {
    'v1.rating.history': jsonEncode({
      'firstUse': '2026-11-01T08:00:00',
      'lastUse': '2027-01-11T08:00:00',
      'daysUsed': 20,
    }),
  };
  const quiet = Duration(seconds: 7);

  testWidgets('asked once, in the calendar, when nothing is touched',
      (tester) async {
    await pumpApp(tester, now: now, settings: known);
    await tester.pump(quiet);
    expect(storeRating.asked, 0, reason: 'in a prayer');

    await tester.tap(tab('ברכות'));
    await tester.pump(quiet);
    expect(storeRating.asked, 0, reason: 'in the blessings');

    await tester.tap(tab('לוח'));
    await tester.pump(const Duration(seconds: 4));
    await tester.tapAt(const Offset(3, 400));
    await tester.pump(const Duration(seconds: 4));
    expect(storeRating.asked, 0, reason: 'the calendar is in use');
    await tester.pump(quiet);
    expect(storeRating.asked, 1);

    await tester.tap(tab('ברכות'));
    await tester.pump();
    await tester.tap(tab('לוח'));
    await tester.pump(quiet);
    expect(storeRating.asked, 1);
  });

  testWidgets('leaving the calendar in time cancels it', (tester) async {
    await pumpApp(tester, now: now, settings: known);
    await tester.tap(tab('לוח'));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(tab('תפילות'));
    await tester.pump(quiet);
    expect(storeRating.asked, 0);
  });

  testWidgets('not for a new user, nor when a widget opened the calendar',
      (tester) async {
    await pumpApp(tester, now: now);
    await tester.tap(tab('לוח'));
    await tester.pump(quiet);
    expect(storeRating.asked, 0);

    await pumpApp(tester, now: now, settings: known);
    homeWidget.tapped.add(WidgetTarget.calendar);
    await tester.pump();
    await tester.pump(quiet);
    expect(storeRating.asked, 0);
  });

  testWidgets('the row in the settings opens the store', (tester) async {
    await pumpApp(tester, now: now);
    await openSettings(tester, 'קשר ומידע');
    final row = find.widgetWithText(ListTile, 'דירוג האפליקציה');
    await settle(tester);
    await shot(tester, 'rating_settings');
    await tester.tap(row);
    expect(storeRating.opened, 1);
    expect(
      (await SharedPreferences.getInstance()).getString('v1.rating.history'),
      contains('"daysUsed":1'),
    );
  });

  group('the invitation in the settings', () {
    const title = 'עוד לא דירגתם את הסידור?';

    Future<void> openWith(WidgetTester tester,
        [Map<String, Object> settings = const {}]) async {
      await pumpApp(tester, now: now, settings: settings);
      await openSettings(tester);
    }

    Future<Map<String, Object>> saved() async => {
          'v1.rating.history': (await SharedPreferences.getInstance())
              .getString('v1.rating.history')!,
        };

    testWidgets('opens the store, and is gone from then on', (tester) async {
      await openWith(tester);
      await shot(tester, 'rating_invitation');
      expect(find.text(title), findsOneWidget);
      await tester.tap(find.text('לדירוג'));
      await settle(tester);
      expect(storeRating.opened, 1);
      expect(find.text(title), findsNothing);
      await openWith(tester, await saved());
      expect(find.text(title), findsNothing);
    });

    testWidgets('may be closed without rating', (tester) async {
      await openWith(tester);
      await tester.tap(find.byTooltip('סגור'));
      await settle(tester);
      expect(storeRating.opened, 0);
      await openWith(tester, await saved());
      expect(find.text(title), findsNothing);
    });

    testWidgets('once answered, no rating is asked for that year',
        (tester) async {
      await pumpApp(tester, now: now, settings: {
        'v1.rating.history': jsonEncode({
          'firstUse': '2026-11-01T08:00:00',
          'daysUsed': 20,
          'invitationAnswered': '2026-12-01T08:00:00',
        }),
      });
      await tester.tap(tab('לוח'));
      await tester.pump(quiet);
      expect(storeRating.asked, 0);
    });
  });

  testWidgets('the nusach and the minyan are changed from the summary',
      (tester) async {
    await pumpApp(tester, now: now);
    await openSettings(tester);
    await tester.tap(find.text('נוסח'));
    await settle(tester);
    await tester.tap(find.text('חב״ד').last);
    await settle(tester);
    await tester.tap(find.text('מניין'));
    await settle(tester);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('v1.settings.nusach'), 'chabad');
    expect(prefs.getBool('v1.settings.with_minyan'), isNotNull);
    expect(find.text('חב״ד'), findsOneWidget);
  });
}
