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
    await tester.tap(tab('הגדרות'));
    await settle(tester);
    for (final (i, title) in const [
      'תפילה לחולים',
      'יארצייט',
      'תזכורות',
      'גופן התפילה',
      'ערכת צבעים',
    ].indexed) {
      final row = find.widgetWithText(ListTile, title);
      await tester.scrollUntilVisible(row, 200,
          scrollable: find.byType(Scrollable).hitTestable().first);
      await tester.ensureVisible(row);
      await settle(tester);
      await tester.tap(row);
      await settle(tester);
      await shot(tester, 'ip_set_$i');
      expect(tester.takeException(), isNull, reason: title);
      await tester.tap(find.byType(BackButton).hitTestable());
      await settle(tester);
    }
  });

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
