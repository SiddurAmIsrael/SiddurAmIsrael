import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/menu_tile.dart';

import '../../support/app_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> open(WidgetTester tester, String title) async {
    await tester.tap(tab('ברכות'));
    await settle(tester);
    final tile = find.widgetWithText(MenuTile, title);
    await scrollTo(tester, tile);
    await tester.tap(tile);
    await settle(tester);
  }

  for (final (title, words) in [
    ('נרות חנוכה', 'נֵר'),
    ('ברכת האילנות', 'כְּלוּם'),
    ('בדיקת חמץ וביעורו', 'חֲמִירָא'),
    ('ברית מילה', 'הַבָּא'),
    ('מגילת איכה', 'בָדָד'),
    ('קינות לליל תשעה באב', 'אוֹי'),
  ]) {
    testWidgets('$title opens from the blessings', (tester) async {
      await pumpApp(tester,
          now: DateTime(2026, 12, 24, 13),
          settings: {'v1.settings.seen_banner': true});
      await open(tester, title);
      await shot(tester, 'occasion_${title.replaceAll(' ', '_')}');
      expect(find.textContaining(words, findRichText: true), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a kinah can be jumped to by its name', (tester) async {
    await pumpApp(tester,
        now: DateTime(2026, 12, 24, 13),
        settings: {'v1.settings.seen_banner': true});
    await open(tester, 'קינות ליום תשעה באב');
    expect(find.textContaining('אל תדום בת עיני'), findsWidgets);
    await tester.tap(find.byIcon(Icons.format_list_bulleted));
    await settle(tester);
    await shot(tester, 'occasion_kinot_list');
    expect(find.textContaining('ספדי והילילי'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
