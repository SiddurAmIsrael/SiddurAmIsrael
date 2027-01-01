import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/presentation/theme/prayer_font.dart';

import '../../support/app_harness.dart';

/// How many separate shapes [text] is drawn with.
Future<int> _shapes(String text, PrayerFont font, FontWeight weight) async {
  const width = 400, height = 400;
  final recorder = ui.PictureRecorder();
  TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: font.family,
          fontWeight: weight,
          fontSize: 200,
          color: Colors.black,
        ),
      ),
      textDirection: TextDirection.rtl,
    )
    ..layout()
    ..paint(Canvas(recorder), const Offset(80, 20));
  final image = await recorder.endRecording().toImage(width, height);
  final pixels = (await image.toByteData())!;
  bool isInk(int i) => pixels.getUint8(i * 4 + 3) > 100;

  final seen = List.filled(width * height, false);
  var shapes = 0;
  for (var start = 0; start < seen.length; start++) {
    if (seen[start] || !isInk(start)) continue;
    shapes++;
    final open = [start];
    seen[start] = true;
    while (open.isNotEmpty) {
      final i = open.removeLast();
      for (final next in [i - 1, i + 1, i - width, i + width]) {
        if (next < 0 || next >= seen.length || seen[next]) continue;
        if (!isInk(next)) continue;
        seen[next] = true;
        open.add(next);
      }
    }
  }
  return shapes;
}

void main() {
  setUpAll(loadAppFonts);

  const meteg = '\u05BD', hiriq = '\u05B4';
  const vowels = {
    'sheva': '\u05B0',
    'hiriq': hiriq,
    'tsere': '\u05B5',
    'segol': '\u05B6',
    'patah': '\u05B7',
    'qamats': '\u05B8',
  };

  for (final font in PrayerFont.values) {
    for (final weight in [FontWeight.w400, FontWeight.w700]) {
      final isBold = weight == FontWeight.w700;
      testWidgets('${font.name}${isBold ? ' bold' : ''}: marks under one '
          'letter stand side by side', (tester) async {
        await tester.runAsync(() async {
          if (font.hasMeteg) {
            for (final letter in 'מנויהרבל'.split('')) {
              for (final MapEntry(key: name, value: vowel) in vowels.entries) {
                expect(
                  await _shapes('$letter$vowel$meteg', font, weight),
                  await _shapes('$letter$vowel', font, weight) + 1,
                  reason: '$letter with $name and meteg',
                );
              }
            }
          }
          // As in Yerushalaim, written without its second yod.
          for (final vowel in [vowels['patah'], vowels['qamats']]) {
            expect(
              await _shapes('ל$vowel$hiriq', font, weight),
              await _shapes('ל$vowel', font, weight) + 1,
            );
          }
        });
      });
    }
  }

  test('no letter of the texts has the same vowel twice, or two that cannot '
      'be read together', () {
    final twice = RegExp('([\u05B0-\u05BC\u05C7])\\1');
    final mixed = RegExp('[\u05B0-\u05B8]\u05B0|\u05B0[\u05B1-\u05B8]');
    for (final dir in ['assets/prayers', 'assets/tehillim']) {
      for (final file in Directory(dir).listSync(recursive: true)) {
        if (file is! File || !file.path.endsWith('.json')) continue;
        final text = jsonDecode(file.readAsStringSync()).toString();
        for (final wrong in [twice, mixed]) {
          final found = wrong.firstMatch(text);
          expect(
            found == null
                ? null
                : text.substring(
                    found.start < 10 ? 0 : found.start - 10,
                    found.end,
                  ),
            isNull,
            reason: file.path,
          );
        }
      }
    }
  });
}
