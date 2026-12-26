import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  /// The mishnayot of [chapter], without their numbers.
  List<String> mishnayot(String folder, int chapter) {
    final file = File('assets/prayers/home/$folder/avot_$chapter.json');
    final sections = (jsonDecode(file.readAsStringSync()) as Map)['sections'];
    return [
      for (final s in sections as List)
        switch ((s as Map)['text']) {
          final List<Object?> lines => lines.join(' '),
          final text => text as String,
        },
    ];
  }

  String letters(String text) => text
      .replaceAll(RegExp('<label>.*?</label>'), '')
      .replaceAll(RegExp('[^א-ת ]'), '');

  const folders = ['common', 'nusach/edot_mizrach'];
  const counts = [18, 16, 23, 29, 24, 11];

  test('every chapter has all its mishnayot, numbered in order', () {
    const ones = ['', 'א', 'ב', 'ג', 'ד', 'ה', 'ו', 'ז', 'ח', 'ט'];
    String number(int n) => switch (n) {
          15 => 'טו',
          16 => 'טז',
          _ => ['', 'י', 'כ'][n ~/ 10] + ones[n % 10],
        };
    for (final folder in folders) {
      for (final (i, count) in counts.indexed) {
        final numbers = [
          for (final m in mishnayot(folder, i + 1))
            if (RegExp('<label>(.*?)</label>').firstMatch(m) case final n?) n[1],
        ];
        expect(numbers, [for (var n = 1; n <= count; n++) number(n)],
            reason: '$folder, chapter ${i + 1}');
      }
    }
  });

  test('the words are the same in every nusach, only "Rabbi" is read apart', () {
    for (var c = 1; c <= 6; c++) {
      final common = mishnayot(folders[0], c);
      final mizrach = mishnayot(folders[1], c);
      expect(common.map(letters), mizrach.map(letters));
      expect(common.join(), isNot(contains('רִבִּי ')));
      // Chapter 6 also has "my master" as an address, which is not a title.
      expect(mizrach.join(), isNot(contains('רַבִּי אוֹמֵר')));
      // Chapters 1 and 5 name no Rabbi.
      if (c != 1 && c != 5) expect(mizrach.join(), contains('רִבִּי '));
    }
  });

  test('no traces of the source are left in the text', () {
    for (final folder in folders) {
      for (var c = 1; c <= 6; c++) {
        for (final m in mishnayot(folder, c)) {
          expect(m, isNot(matches(RegExp('[\u0591-\u05af\\[\\]{}|\u200d]'))));
          expect(m.trimRight(), endsWith(':'));
        }
      }
    }
  });
}
