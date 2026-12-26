import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siddur_am_israel_chai/presentation/theme/siddur_typesetting.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/menu_tile.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/rich_prayer_text.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/siddur_page.dart';

import '../../support/app_harness.dart';

const _siddur = {
  'v1.settings.seen_banner': true,
  'v1.settings.page_design': 'siddur',
};
final _now = DateTime(2026, 12, 24, 13);

void main() {
  setUpAll(loadAppFonts);

  group('typesetting', () {
    const long = 'ברוך אתה ה׳ אלהינו ואלהי אבותינו אלהי אברהם אלהי יצחק';

    test('the opening word of a section is large', () {
      expect(SiddurTypesetting.set(long, id: 'x', opens: true),
          startsWith('<opening>ברוך</opening> אתה'));
      expect(SiddurTypesetting.set(long, id: 'x', opens: false), long);
    });

    test('after an instruction, and inside words of today', () {
      expect(
          SiddurTypesetting.set('<rubric>בחנוכה:</rubric>\n<today>$long</today>',
              id: 'x', opens: true),
          contains('<today><opening>ברוך</opening> אתה'));
    });

    test('a short line stays as it is, in the middle', () {
      const line = 'אדני שפתי תפתח ופי יגיד תהלתך:';
      expect(SiddurTypesetting.isShortLine(line), isTrue);
      expect(SiddurTypesetting.isShortLine(long), isFalse);
      expect(SiddurTypesetting.isShortLine('אמן\nאמן'), isFalse);
      expect(SiddurTypesetting.set(line, id: 'x', opens: true), line);
    });

    test('numbered passages and the verses of Ashrei have a bold first word',
        () {
      expect(
          SiddurTypesetting.set('<label>א</label> $long',
              id: 'x', opens: false),
          startsWith('<label>א</label> <first>ברוך</first> אתה'));
      expect(
          SiddurTypesetting.set('אשרי $long: תהלה לדוד:',
              id: 'ashrei', opens: true),
          allOf(startsWith('<opening>אשרי</opening> ברוך'),
              endsWith(':\n<first>תהלה</first> לדוד:')));
    });

    test('no word is added or lost', () {
      String words(String s) =>
          s.replaceAll(RegExp('<[^>]+>'), '').replaceAll(RegExp(r'\s+'), ' ');
      const text = '<label>א</label> $long: $long:\n<today>$long</today>';
      for (final id in ['x', 'ashrei']) {
        expect(words(SiddurTypesetting.set(text, id: id, opens: true)),
            words(text));
      }
    });
  });

  testWidgets('the last line stands in the middle', (tester) async {
    Future<List<double>> ink(bool centred) async {
      await tester.pumpWidget(MaterialApp(
        home: Center(
          child: RepaintBoundary(
            key: const ValueKey('ink'),
            child: ColoredBox(
              color: Colors.white,
              child: SizedBox(
                width: 200,
                child: RichPrayerText(
                  text: ('שלום ' * 9).trim(),
                  style: const TextStyle(
                      fontFamily: 'NotoSerifHebrew', fontSize: 22, height: 1.5),
                  hasCentredEnd: centred,
                ),
              ),
            ),
          ),
        ),
      ));
      final box = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('ink')));
      final (image, data) = (await tester.runAsync(() async {
        final image = await box.toImage();
        return (image, (await image.toByteData())!);
      }))!;
      final w = image.width, h = image.height;
      // Where the last row of 33 pixels has ink.
      final dark = [
        for (var y = h - 30; y < h; y++)
          for (var x = 0; x < w; x++)
            if (data.getUint8((y * w + x) * 4 + 1) < 100) x.toDouble(),
      ]..sort();
      return [dark.first, w - 1 - dark.last];
    }

    final plain = await ink(false);
    expect(plain[0] - plain[1], greaterThan(20));
    final centred = await ink(true);
    expect((centred[0] - centred[1]).abs(), lessThan(4));
  });

  testWidgets('it is chosen in the settings and kept; the default is regular',
      (tester) async {
    await pumpApp(tester,
        now: _now,
        size: const Size(390, 3600),
        settings: {'v1.settings.seen_banner': true});
    await tester.tap(tab('הגדרות'));
    await settle(tester);
    expect(
        find.descendant(
            of: find.widgetWithText(ListTile, 'תצוגת התפילה'),
            matching: find.text('רגיל')),
        findsOneWidget);
    await tester.tap(find.text('תצוגת התפילה'));
    await settle(tester);
    await tester.tap(find.text('כמו סידור'));
    await settle(tester);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('v1.settings.page_design'), 'siddur');
  });

  for (final (name, size, scale, theme) in const [
    ('phone', Size(390, 844), 1.0, 'light'),
    ('dark', Size(390, 844), 1.0, 'dark'),
    ('large', Size(320, 640), 1.6, 'light'),
    ('ipad', Size(1032, 1376), 1.0, 'light'),
    ('mini', Size(744, 1133), 1.0, 'light'),
  ]) {
    testWidgets('prayers and Tehillim fit: $name', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester, now: _now, size: size, settings: {
        ..._siddur,
        'v1.settings.theme_mode': theme,
      });
      Future<void> look(String page) async {
        expect(find.byType(SiddurHeading), findsWidgets);
        await shot(tester, 'sid_${name}_$page');
        await tester.drag(find.byType(CustomScrollView).last,
            Offset(0, -size.height * .6));
        await settle(tester);
        await shot(tester, 'sid_${name}_${page}_2');
        expect(tester.takeException(), isNull);
      }

      await tester.tap(tab('ברכות'));
      await settle(tester);
      for (final title in ['קריאת שמע על המיטה', 'קינות לליל תשעה באב']) {
        final tile = find.widgetWithText(MenuTile, title);
        await scrollTo(tester, tile);
        await tester.tap(tile);
        await settle(tester);
        await look(title.split(' ').first);
        await tester.tap(find.byType(BackButton));
        await settle(tester);
      }
      await tester.tap(tab('תהילים'));
      await settle(tester);
      final chapter = find.text('כ׳');
      await scrollTo(tester, chapter);
      await tester.tap(chapter);
      await settle(tester);
      expect(find.byType(SiddurHeading), findsOneWidget);
      await shot(tester, 'sid_${name}_tehillim');
      expect(tester.takeException(), isNull);
    });
  }
}
