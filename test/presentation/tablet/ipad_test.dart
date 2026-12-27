import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/presentation/layout/page_width.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/menu_tile.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/prayer_text_widget.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/side_menu.dart';

import '../../support/app_harness.dart';

const _mini = Size(744, 1133);
const _pro = Size(1032, 1376);
const _onItsSide = Size(1194, 834);

const _tabs = ['תפילות', 'ברכות', 'תהילים', 'לוח', 'הגדרות'];
final _now = DateTime(2026, 12, 24, 13);

void main() {
  setUpAll(loadAppFonts);

  for (final (name, size, scale, language) in const [
    ('mini', _mini, 1.0, 'he'),
    ('pro', _pro, 1.0, 'he'),
    ('land', _onItsSide, 1.0, 'he'),
    ('large_text', _mini, 1.6, 'he'),
  ]) {
    testWidgets('every tab fits an iPad: $name', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester, now: _now, size: size, settings: {
        'v1.settings.seen_banner': true,
        'v1.settings.app_language': language,
      });
      expect(find.byType(NavigationBar), findsNothing);
      await shot(tester, 'ip_${name}_0');
      for (final (i, label) in _tabs.indexed) {
        await tester.tap(tab(label));
        await settle(tester);
        await shot(tester, 'ip_${name}_${i + 1}');
        expect(tester.takeException(), isNull, reason: label);
      }
    });
  }

  testWidgets('every page behind the settings fits an iPad', (tester) async {
    await pumpApp(tester, now: _now, size: _onItsSide, settings: {
      'v1.settings.seen_banner': true,
      'v1.reading.yahrzeits':
          '[{"name":"משה בן שרה","year":5780,"month":10,"day":14,"adar":null}]',
    });
    for (final (i, (part, title)) in const [
      ('התפילה שלי', 'תפילה לחולים'),
      ('התפילה שלי', 'יארצייט'),
      ('טקסט וקריאה', 'גופן התפילה'),
      ('מראה ושפה', 'ערכת צבעים'),
      ('מקום וזמנים', null),
      ('קשר ומידע', null),
      ('תזכורות', null),
    ].indexed) {
      await openSettings(tester, part);
      if (title != null) {
        await tester.tap(find.widgetWithText(ListTile, title));
        await settle(tester);
      }
      await shot(tester, 'ip_set_$i');
      expect(tester.takeException(), isNull, reason: title ?? part);
      for (var back = title == null ? 1 : 2; back > 0; back--) {
        await tester.tap(find.byType(BackButton).hitTestable());
        await settle(tester);
      }
    }
  });

  for (final size in const [_mini, _pro]) {
    testWidgets('long words of a tile stay inside it: ${size.width}',
        (tester) async {
      await pumpApp(tester, now: _now, size: size, settings: {
        'v1.settings.seen_banner': true,
        'v1.settings.app_language': 'es',
      });
      await tester.tap(tab('Berajot'));
      await settle(tester);
      final tiles = find.byType(MenuTile);
      expect(tiles, findsWidgets);
      for (final tile in tiles.evaluate()) {
        final card = find.descendant(
            of: find.byElementPredicate((e) => e == tile),
            matching: find.byType(InkWell));
        final texts = find.descendant(of: card, matching: find.byType(Text));
        for (var i = 0; i < texts.evaluate().length; i++) {
          expect(tester.getBottomLeft(texts.at(i)).dy,
              lessThanOrEqualTo(tester.getBottomLeft(card).dy - 10));
        }
      }
    });
  }

  testWidgets('a line of prayer is never wider than the reading column',
      (tester) async {
    await pumpApp(tester, now: _now, size: _pro);
    for (final e in find.byType(PrayerTextWidget).evaluate()) {
      expect(e.size!.width, lessThanOrEqualTo(readingWidth));
    }
  });

  testWidgets('the prayer scrolls from the margin beside the text',
      (tester) async {
    await pumpApp(tester, now: _now, size: _onItsSide);
    final text = find.byType(PrayerTextWidget).first;
    final before = tester.getTopLeft(text).dy;
    await tester.dragFrom(const Offset(20, 600), const Offset(0, -300));
    await tester.pump();
    expect(tester.getTopLeft(text).dy, lessThan(before));
  });

  testWidgets('turning the iPad keeps the open page', (tester) async {
    await pumpApp(tester, now: _now, size: _onItsSide);
    await tester.tap(tab('ברכות'));
    await settle(tester);
    await tester.tap(find.widgetWithText(MenuTile, 'ברכת המזון'));
    await settle(tester);
    // The blessing is open over the list of blessings.
    final onList = find.widgetWithText(MenuTile, 'ברכת המזון').hitTestable();
    expect(onList, findsNothing);
    // Upright, and then in half of the screen, as a phone.
    for (final size in const [Size(834, 1194), Size(590, 834)]) {
      tester.view.physicalSize = size;
      await settle(tester);
      expect(onList, findsNothing);
      expect(find.byType(PrayerTextWidget).hitTestable(), findsWidgets);
      expect(tester.takeException(), isNull);
    }
    expect(find.byType(SideMenu), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  for (final (language, edge) in const [('he', 928.0), ('en', 0.0)]) {
    testWidgets('the menu is where the language begins: $language',
        (tester) async {
      await pumpApp(tester,
          now: _now,
          size: _pro,
          settings: {'v1.settings.app_language': language});
      expect(tester.getTopLeft(find.byType(SideMenu)).dx, edge);
    });
  }

  test('a phone on its side keeps the bottom menu', () {
    expect(hasSideMenu(const Size(932, 430)), isFalse);
    expect(hasSideMenu(_mini), isTrue);
  });
}
