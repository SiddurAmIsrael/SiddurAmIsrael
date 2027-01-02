import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siddur_am_israel_chai/presentation/constants/prayer_sections.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/prayer_text_widget.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/section_stepper.dart';

import '../support/app_harness.dart';

const _anchor = 'tachanun_header';

/// "תחנון" can be jumped to at Shacharit and Mincha, wherever it begins.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAppFonts);

  final wednesday = DateTime(2027, 1, 6, 11);
  final thursday = DateTime(2027, 1, 7, 11);
  final roshChodesh = DateTime(2027, 2, 8, 11);
  final prayers = {'shacharit': shacharitProvider, 'mincha': minchaProvider};

  Future<List<String>> ids(String prayer, String nusach, DateTime now) async {
    SharedPreferences.setMockInitialValues({'v1.settings.nusach': nusach});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        devDateTimeOverrideProvider.overrideWith((ref) => now),
      ],
    );
    addTearDown(c.dispose);
    return [for (final s in await c.read(prayers[prayer]!.future)) s.id];
  }

  // What Tachanun opens with.
  const opening = {
    'ashkenaz': 'vidui_intro',
    'sfard': 'vidui_intro',
    'edot_mizrach': 'vidui_yud_gimel_midot',
    'chabad': 'vidui_intro',
  };

  for (final prayer in prayers.keys) {
    for (final MapEntry(key: nusach, value: first) in opening.entries) {
      test('$prayer, $nusach: the place is where Tachanun begins', () async {
        for (final day in [wednesday, thursday]) {
          final all = await ids(prayer, nusach, day);
          expect(
            all.where((id) => id == _anchor),
            hasLength(1),
            reason: '$day',
          );
          expect(all[all.indexOf(_anchor) + 1], first, reason: '$day');
        }
        expect(
          await ids(prayer, nusach, roshChodesh),
          isNot(contains(_anchor)),
        );
      });
    }
  }

  test('the place is called תחנון', () {
    expect(findPrayerSection(_anchor, 0, {})?.label, 'תחנון');
  });

  for (final (prayer, hour) in [('shacharit', 8), ('mincha', 13)]) {
    testWidgets('$prayer: tapping תחנון shows its beginning', (tester) async {
      await pumpApp(
        tester,
        now: DateTime(2027, 1, 6, hour, 20),
        settings: {'v1.settings.nusach': 'sfard'},
      );
      // Through the list of the parts, as a reader does.
      await tester.tap(find.byIcon(Icons.format_list_bulleted));
      await settle(tester);
      final row = find.descendant(
        of: find.byType(DraggableScrollableSheet),
        matching: find.text('תחנון'),
      );
      await tester.scrollUntilVisible(
        row,
        100,
        scrollable: find.descendant(
          of: find.byType(DraggableScrollableSheet),
          matching: find.byType(Scrollable),
        ),
      );
      await settle(tester);
      await shot(tester, 'tachanun_list_$prayer');
      await tester.tap(row);
      await settle(tester);
      await shot(tester, 'tachanun_$prayer');

      final opening = find.byWidgetPredicate(
        (w) => w is PrayerTextWidget && w.segment.id == 'vidui_intro',
      );
      final headerBottom = tester.getBottomLeft(find.byType(SectionStepper)).dy;
      expect(tester.getTopLeft(opening).dy, closeTo(headerBottom, 1.5));
    });
  }
}
