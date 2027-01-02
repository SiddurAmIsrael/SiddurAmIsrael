import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  const stored =
      '[{"name":"משה בן שרה","year":5780,"month":10,"day":14,"adar":null},'
      '{"name":"רחל בת לאה","year":5783,"month":12,"day":7,"adar":"both"}]';

  Future<void> openScreen(WidgetTester tester) async {
    await openSettings(tester, 'התפילה שלי');
    final row = find.widgetWithText(ListTile, 'יארצייט');
    await tester.dragUntilVisible(
        row, find.byType(ListView).hitTestable(), const Offset(0, -150));
    await settle(tester);
    await tester.tap(row);
    await settle(tester);
  }

  testWidgets('a yahrzeit is added, kept and removed', (tester) async {
    await pumpApp(tester, now: DateTime(2026, 12, 24, 13));
    await openScreen(tester);
    await shot(tester, 'yz_1_empty');

    await tester.enterText(find.byType(TextField), 'משה בן שרה');
    await tester.pump();
    final add = find.widgetWithText(FilledButton, 'הוספה');
    await tester.ensureVisible(add);
    await tester.pump();
    await tester.tap(add);
    await settle(tester);
    final prefs = await SharedPreferences.getInstance();
    // 14 Tevet 5787, the day itself.
    expect(prefs.getString('v1.reading.yahrzeits'),
        '[{"name":"משה בן שרה","year":5787,"month":10,"day":14,"adar":null}]');
    await tester.dragUntilVisible(find.byTooltip('הסרה'),
        find.byType(ListView).hitTestable(), const Offset(0, 200));
    await tester.tap(find.byTooltip('הסרה'));
    await settle(tester);
    expect(prefs.getString('v1.reading.yahrzeits'), '[]');
  });

  testWidgets('the list shows the next date, and Adar has a choice',
      (tester) async {
    await pumpApp(tester,
        now: DateTime(2026, 12, 20, 13),
        settings: {'v1.reading.yahrzeits': stored});
    await openScreen(tester);
    await shot(tester, 'yz_2_list');
    expect(find.textContaining('יום חמישי, י״ד טבת תשפ״ז'), findsOneWidget);
    expect(find.textContaining('ז׳ אדר א׳ תשפ״ז'), findsOneWidget);
  });

  testWidgets('on the day it is on the home screen and in the calendar',
      (tester) async {
    await pumpApp(tester,
        now: DateTime(2026, 12, 24, 13),
        settings: {'v1.reading.yahrzeits': stored});
    await tester.tap(tab('תפילות'));
    await settle(tester);
    expect(find.text('היום היארצייט'), findsOneWidget);
    await shot(tester, 'yz_3_home');
    await tester.tap(find.text('משה בן שרה'));
    await settle(tester);
    await shot(tester, 'yz_4_tehillim');
    expect(find.text('פרק קי״ט'), findsOneWidget);
    await tester.tap(find.textContaining('7 פרקים'));
    await settle(tester);
    expect(find.text('פרק ל״ג'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester,
        now: DateTime(2026, 12, 24, 13),
        size: const Size(320, 568),
        settings: {'v1.reading.yahrzeits': stored});
    await openScreen(tester);
    await shot(tester, 'yz_5_small');
    await tester.drag(
        find.byType(ListView).hitTestable(), const Offset(0, -500));
    await settle(tester);
    expect(tester.takeException(), isNull);
  });
}
