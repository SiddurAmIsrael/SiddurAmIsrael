import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/menu_tile.dart';

import '../../support/app_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> open(WidgetTester tester) async {
    await tester.tap(tab('ברכות'));
    await settle(tester);
    final tile = find.widgetWithText(MenuTile, 'פרקי אבות');
    await scrollTo(tester, tile);
    await tester.tap(tile);
    await settle(tester);
  }

  testWidgets('in season the chapter of the week comes first', (tester) async {
    // The week of the last Shabbat before Shavuot.
    await pumpApp(tester, now: DateTime(2026, 5, 13, 13), settings: {
      'v1.settings.seen_banner': true,
    });
    await open(tester);
    await shot(tester, 'avot_1_week');
    expect(find.text('לשבת הקרובה'), findsOneWidget);
    // The sixth chapter: at the top and in the list.
    expect(find.text('פרקי אבות, פרק ו׳', skipOffstage: false), findsNWidgets(2));
    await tester.tap(find.text('פרקי אבות, פרק ו׳').first);
    await settle(tester);
    await shot(tester, 'avot_2_text');
    expect(find.textContaining('חֵלֶק לָעוֹלָם', findRichText: true),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('out of season there are only the chapters', (tester) async {
    await pumpApp(tester, now: DateTime(2026, 12, 24, 13));
    await open(tester);
    expect(find.text('לשבת הקרובה'), findsNothing);
    expect(find.text('פרקי אבות, פרק א׳'), findsOneWidget);
  });

  testWidgets('the season follows the nusach until it is chosen',
      (tester) async {
    // After Shavuot, in Edot HaMizrach.
    await pumpApp(tester,
        now: DateTime(2026, 6, 10, 13), size: const Size(390, 3400));
    await openSettings(tester, 'התפילה שלי');
    expect(find.text('מפסח עד שבועות'), findsOneWidget);
    await tester.tap(find.text('פרקי אבות בשבת'));
    await settle(tester);
    await tester.tap(find.text('מפסח עד ראש השנה').last);
    await settle(tester);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('v1.settings.avot_season'), 'untilRoshHashana');
    await tester.tap(find.byType(BackButton).hitTestable());
    await settle(tester);
    await open(tester);
    expect(find.text('לשבת הקרובה'), findsOneWidget);
  });

  testWidgets('the search finds words of Pirkei Avot', (tester) async {
    await pumpApp(tester, now: DateTime(2026, 12, 24, 13));
    await tester.tap(tab('ברכות'));
    await settle(tester);
    await tester.tap(find.byIcon(Icons.search).hitTestable());
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'איזהו עשיר השמח בחלקו');
    await settle(tester);
    await shot(tester, 'avot_3_search');
    await tester.tap(find.textContaining('פרק ד׳').first);
    await settle(tester);
    await shot(tester, 'avot_4_found');
    expect(tester.takeException(), isNull);
  });
}
