import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Women's versions change only what the woman says about herself; Hashem is
/// always addressed in the masculine.
void main() {
  final marks = RegExp('[\u0591-\u05bd\u05bf-\u05c7]');

  test('no text addresses Hashem in the feminine', () {
    final feminine = RegExp('עשתני|ברוכה את(ה)?[ ",:]|ברוכה יהוה');
    final files = Directory('assets/prayers')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'));
    expect(files, isNotEmpty);
    for (final file in files) {
      final letters = file.readAsStringSync().replaceAll(marks, '');
      expect(letters, isNot(contains(feminine)), reason: file.path);
    }
  });

  test('the morning blessings read "עשני" for men and women', () {
    for (final id in ['shelo_asani_goy', 'shelo_asani_eved']) {
      final letters = File(
              'assets/prayers/shacharit/lifnei_hatfila/common/$id.json')
          .readAsStringSync()
          .replaceAll(marks, '');
      expect('שלא עשני'.allMatches(letters), hasLength(2), reason: id);
    }
  });
}
