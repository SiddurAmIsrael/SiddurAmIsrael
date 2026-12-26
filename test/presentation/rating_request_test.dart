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
    await tester.tap(tab('הגדרות'));
    await settle(tester);
    final row = find.widgetWithText(ListTile, 'דירוג האפליקציה');
    await tester.dragUntilVisible(
        row, find.byType(ListView).hitTestable(), const Offset(0, -200));
    await settle(tester);
    await shot(tester, 'rating_settings');
    await tester.tap(row);
    expect(storeRating.opened, 1);
    expect(
      (await SharedPreferences.getInstance()).getString('v1.rating.history'),
      contains('"daysUsed":1'),
    );
  });
}
