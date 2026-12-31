import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/presentation/pages/tehillim/tehillim_reader_screen.dart';
import 'package:siddur_am_israel_chai/presentation/theme/prayer_font.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/rich_prayer_text.dart';

import '../../support/app_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  final thursday = DateTime(2026, 12, 24, 13, 20);
  final marks = RegExp('[\u0591-\u05BD\u05BF-\u05C2\u05C4-\u05C7]');

  /// All the words on the screen, without vowels.
  String words(WidgetTester tester) => [
    for (final t in tester.widgetList<RichText>(
      find.byType(RichText, skipOffstage: false),
    ))
      t.text.toPlainText(),
  ].join(' ').replaceAll(marks, '');

  /// The text of the prayer on the screen, without vowels.
  String prayer(WidgetTester tester) => [
    for (final t in tester.widgetList<RichPrayerText>(
      find.byType(RichPrayerText, skipOffstage: false),
    ))
      t.text,
  ].join(' ').replaceAll(marks, '');

  testWidgets('the Names are shown, until the switch is turned off', (
    tester,
  ) async {
    await pumpApp(tester, now: thursday);
    expect(prayer(tester), contains('יהוה'));

    await openSettings(tester, 'טקסט וקריאה');
    final row = find.widgetWithText(SwitchListTile, 'הצגת השם המפורש');
    await tester.ensureVisible(row);
    await settle(tester);
    expect(tester.widget<SwitchListTile>(row).value, isTrue);
    await shot(tester, 'divine_names_setting');
    await tester.tap(row);
    await settle(tester);
    expect(tester.widget<SwitchListTile>(row).value, isFalse);
    // The prayer behind the settings follows at once.
    expect(prayer(tester), isNot(contains('יהוה')));
    expect(prayer(tester), contains('ה׳'));
  });

  for (final design in ['regular', 'siddur']) {
    for (final font in PrayerFont.values) {
      testWidgets('$design, ${font.name}: ה׳ and אלקינו in their place', (
        tester,
      ) async {
        await pumpApp(
          tester,
          now: thursday,
          settings: {
            'v1.settings.show_divine_names': false,
            'v1.settings.page_design': design,
            'v1.settings.prayer_font': font.name,
          },
        );
        final all = prayer(tester);
        expect(all, contains('ברוך אתה ה׳'));
        expect(all, contains('אלקינו'));
        expect(all, isNot(matches(RegExp('יהוה|אלהי|(?<![א-ת])אדני'))));
        await tester.drag(
          find.byType(CustomScrollView).first,
          const Offset(0, -1500),
        );
        await settle(tester);
        await shot(tester, 'divine_names_${design}_${font.name}');
      });
    }
  }

  for (final design in ['regular', 'siddur']) {
    for (final areShown in [true, false]) {
      testWidgets('Tehillim, $design, the Names shown: $areShown', (
        tester,
      ) async {
        await pumpApp(
          tester,
          now: thursday,
          settings: {
            'v1.settings.show_divine_names': areShown,
            'v1.settings.page_design': design,
          },
        );
        await tester.tap(tab('תהילים'));
        await settle(tester);
        await tester.tap(find.text('היום בחודש'));
        await settle(tester);
        await shot(tester, 'tehillim_names_${design}_$areShown');
        final psalms = find.byType(TehillimReaderScreen);
        final names = RegExp('יהוה|אלהי|(?<![א-ת])אדני');
        final all = [
          for (final t in tester.widgetList<RichText>(
            find.descendant(of: psalms, matching: find.byType(RichText)),
          ))
            t.text.toPlainText(),
        ].join(' ').replaceAll(marks, '');
        expect(names.hasMatch(all), areShown);
        expect(all.contains('ה׳') && all.contains('אלקים'), !areShown);
      });
    }
  }

  testWidgets('a search finds the words and shows them without the Names', (
    tester,
  ) async {
    await pumpApp(
      tester,
      now: thursday,
      settings: {'v1.settings.show_divine_names': false},
    );
    await tester.tap(tab('תפילות'));
    await settle(tester);
    await tester.tap(find.byIcon(Icons.search).first);
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'אלהי נשמה');
    await settle(tester);
    await shot(tester, 'divine_names_search');
    expect(words(tester), contains('אלקי נשמה'));
    // What was typed stays as it was.
    expect('אלהי'.allMatches(words(tester)).length, lessThanOrEqualTo(1));
  });
}
