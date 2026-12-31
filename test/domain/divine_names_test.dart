import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/domain/services/divine_names.dart';

void main() {
  const hidden = DivineNames(areShown: false);
  const shown = DivineNames(areShown: true);

  test('with the Names shown the text is as it was', () {
    const text = 'בָּרוּךְ אַתָּה יְהֹוָה אֱלֹהֵֽינוּ';
    expect(shown.write(text), text);
    expect(shown.offsetIn(text, 20), 20);
  });

  test('what stands in place of each Name', () {
    const cases = {
      'בָּרוּךְ אַתָּה יְהֹוָה אֱלֹהֵֽינוּ מֶֽלֶךְ':
          'בָּרוּךְ אַתָּה ה׳ אֱלֹקֵֽינוּ מֶֽלֶךְ',
      'לַיהֹוָה הַיְשׁוּעָה': 'לַה׳ הַיְשׁוּעָה',
      'אֶת־יְהֹוָה׃': 'אֶת־ה׳׃',
      'אֲדֹנָי שְׂפָתַי תִּפְתָּח': 'ה׳ שְׂפָתַי תִּפְתָּח',
      'נַפְשִׁי לַאדֹנָי': 'נַפְשִׁי לַה׳',
      'אֲדֹנָי יֱהֹוִה': 'ה׳ אֱלֹקִים',
      'וְלֵיהֹוִה אֲדֹנָי': 'וְלֵאלֹקִים ה׳',
      'אֱלֹהִים אֱלֹהַי וֵאלֹהֵי': 'אֱלֹקִים אֱלֹקַי וֵאלֹקֵי',
      'אֱלוֹהַּ כָּל בְּרִיָּה': 'אֱלוֹקַ כָּל בְּרִיָּה',
      'בֵּאלָהָא': 'בֵּאלָקָא',
      '(יאהדונה"י)': '(ה׳)',
      'יהו״ה': 'ה׳',
    };
    cases.forEach((text, expected) => expect(hidden.write(text), expected));
  });

  test('words that only look like a Name stay', () {
    for (final text in [
      'אֵלֶּה הַדְּבָרִים',
      'וַיָּבֹא אֲלֵהֶם',
      'גְּאֻלָּה',
      'שְׁמָעֵֽנוּ אֲדֹנִי',
      'אַדְנֵי הַקֹּדֶשׁ',
      'אֲדוֹנֵי הָאֲדוֹנִים',
      'אֲדוֹן עוֹלָם',
      'אֵלִיָּהוּ הַנָּבִיא',
      'יְהוּדָה',
      'יָּהוּ הַנָּבִיא',
    ]) {
      expect(hidden.write(text), text);
    }
  });

  test('a place in the text is found after the change', () {
    const text = 'בָּרוּךְ אַתָּה יְהֹוָה אֱלֹהֵֽינוּ מֶֽלֶךְ הָעוֹלָם';
    final written = hidden.write(text);
    for (final word in ['אַתָּה', 'מֶֽלֶךְ', 'הָעוֹלָם']) {
      expect(hidden.offsetIn(text, text.indexOf(word)), written.indexOf(word));
    }
    final name = text.indexOf('יְהֹוָה');
    expect(hidden.offsetIn(text, name), written.indexOf('ה׳'));
    expect(hidden.offsetIn(text, name + 3), written.indexOf('ה׳') + 2);
    expect(hidden.offsetIn(text, text.length), written.length);
  });

  test('no text of the app keeps a Name', () {
    final marks = RegExp('[\u0591-\u05BD\u05BF-\u05C2\u05C4-\u05C7]');
    // A kamatz tells Adnut from "my master" and from the sockets of the
    // Tabernacle.
    final adnut = RegExp('א[^א-ת ]*ד[^א-ת ]*נ[^א-ת ]*\u05B8[^א-ת ]*י(?![א-ת])');
    final name = RegExp('יהו["״]?ה(?![א-ת])|הדונה|אלה[יוא]|אלוה');
    var changed = 0;

    void check(String text, String file) {
      final written = hidden.write(text);
      if (written != text) changed++;
      final plain = written.replaceAll(RegExp('<[^>]+>'), '');
      expect(adnut.hasMatch(plain), isFalse, reason: '$file: $plain');
      final letters = plain.replaceAll(marks, '');
      expect(name.firstMatch(letters), isNull, reason: '$file: $letters');
      // The number of words is what a searched place is counted by.
      expect(written.split(' ').length, text.split(' ').length);
    }

    void visit(Object? json, String file) {
      switch (json) {
        case final String text:
          check(text, file);
        // As the parser joins them.
        case final List<Object?> list when list.every((e) => e is String):
          check(list.join(' '), file);
        case final List<Object?> list:
          for (final e in list) {
            visit(e, file);
          }
        case final Map<String, Object?> map:
          for (final e in map.values) {
            visit(e, file);
          }
      }
    }

    for (final dir in ['assets/prayers', 'assets/tehillim']) {
      for (final f in Directory(dir).listSync(recursive: true)) {
        if (f is File && f.path.endsWith('.json')) {
          visit(jsonDecode(f.readAsStringSync()), f.path);
        }
      }
    }
    expect(changed, greaterThan(1000));
  });
}
