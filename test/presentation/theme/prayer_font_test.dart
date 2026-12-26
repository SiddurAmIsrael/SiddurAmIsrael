import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:siddur_am_israel_chai/presentation/i18n/app_locale.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/theme/prayer_font.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/rich_prayer_text.dart';

import '../../support/app_harness.dart';

/// The characters [font] can draw, from its cmap table (format 4).
Set<int> _characters(ByteData font) {
  final result = <int>{};
  for (var i = 0; i < font.getUint16(4); i++) {
    final entry = 12 + i * 16;
    if (font.getUint32(entry) != 0x636D6170) continue; // 'cmap'
    final cmap = font.getUint32(entry + 8);
    for (var t = 0; t < font.getUint16(cmap + 2); t++) {
      final table = cmap + font.getUint32(cmap + 4 + t * 8 + 4);
      if (font.getUint16(table) != 4) continue;
      final size = font.getUint16(table + 6);
      for (var s = 0; s < size; s += 2) {
        final end = font.getUint16(table + 14 + s);
        final start = font.getUint16(table + 16 + size + s);
        for (var c = start; c <= end && c != 0xFFFF; c++) {
          result.add(c);
        }
      }
    }
  }
  return result;
}

void main() {
  setUpAll(loadAppFonts);

  test('every font draws every letter and vowel of the prayers', () {
    final texts = [
      for (final dir in ['assets/prayers', 'assets/tehillim'])
        for (final file in Directory(dir).listSync(recursive: true))
          if (file is File &&
              file.path.endsWith('.json') &&
              !file.path.contains('template'))
            jsonDecode(file.readAsStringSync()).toString(),
    ];
    for (final font in PrayerFont.values) {
      final needed = <int>{
        for (final text in texts)
          if (font.forText(text) == font) ...font.write(text).runes,
      }.where((c) => c >= 0x591 && c <= 0x5F4 || c >= 0xFB1D && c <= 0xFB4F);
      for (final weight in ['Regular', 'Bold']) {
        final file = File('assets/fonts/${font.family}-$weight.ttf');
        final drawn = _characters(ByteData.sublistView(file.readAsBytesSync()));
        expect(
          [for (final c in needed) if (!drawn.contains(c)) c.toRadixString(16)],
          isEmpty,
          reason: '${font.name} $weight',
        );
      }
    }
  });

  test('cantillation stays in the default font where the font lacks it', () {
    const shema = 'שְׁמַ֖ע יִשְׂרָאֵ֑ל';
    expect(PrayerFont.david.forText(shema), PrayerFont.notoSerif);
    expect(PrayerFont.rashi.forText(shema), PrayerFont.rashi);
    expect(PrayerFont.david.forText('שְׁמַע יִשְׂרָאֵל'), PrayerFont.david);
  });

  test('only the meteg is left out, and only where the font lacks it', () {
    const text = 'מֶֽלֶךְ';
    expect(PrayerFont.alef.write(text), 'מֶלֶךְ');
    expect(PrayerFont.frankRuhl.write(text), text);
    expect(PrayerFont.rashi.write('\uFB31'), '\u05D1\u05BC');
  });

  test('every font has a name in every language, and its licence', () {
    for (final font in PrayerFont.values) {
      for (final language in AppLanguage.values) {
        final key = 'font_${font.name}';
        expect(AppStrings(language).t(key), isNot(key));
      }
      expect(File('assets/fonts/${font.family}-OFL.txt').existsSync(), isTrue);
    }
    expect(PrayerFont.byName('unknown'), PrayerFont.notoSerif);
  });

  testWidgets('a font is chosen in the settings, kept and used in a prayer',
      (tester) async {
    await pumpApp(tester, now: DateTime(2026, 12, 24, 13));
    await openSettings(tester, 'טקסט וקריאה');
    final tile = find.widgetWithText(ListTile, 'גופן התפילה');
    await tester.dragUntilVisible(
        tile, find.byType(ListView).hitTestable().last, const Offset(0, -200));
    await settle(tester);
    await tester.tap(tile);
    await settle(tester);
    await shot(tester, 'fonts_1_choice');
    await tester.tap(find.text('פרנק ריהל'));
    await settle(tester);
    expect(
      (await SharedPreferences.getInstance())
          .getString('v1.settings.prayer_font'),
      'frankRuhl',
    );
    await tester.tap(find.byType(BackButton).last);
    await settle(tester);
    await shot(tester, 'fonts_2_settings');
    await tester.tap(find.byType(BackButton).hitTestable());
    await settle(tester);

    await tester.tap(find.byType(NavigationDestination).first);
    await settle(tester);
    await tester.tap(find.text('מנחה').first);
    await settle(tester);
    await shot(tester, 'fonts_3_mincha');
    final texts = tester.widgetList<RichPrayerText>(find.byType(RichPrayerText));
    expect(texts, isNotEmpty);
    expect(texts.first.style.fontFamily, PrayerFont.frankRuhl.family);
  });

  testWidgets('the choice fits a small phone with large text, by night',
      (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(
      tester,
      now: DateTime(2026, 12, 24, 19),
      size: const Size(320, 568),
      settings: {
        'v1.settings.theme_mode': 'dark',
        'v1.settings.prayer_font': 'cardo',
      },
    );
    await openSettings(tester, 'טקסט וקריאה');
    final tile = find.widgetWithText(ListTile, 'גופן התפילה');
    await tester.dragUntilVisible(
        tile, find.byType(ListView).hitTestable().last, const Offset(0, -150));
    await settle(tester);
    await tester.tap(tile);
    await settle(tester);
    await shot(tester, 'fonts_4_small_dark');
    expect(tester.takeException(), isNull);
  });
}
