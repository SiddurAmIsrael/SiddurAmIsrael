import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/core/utils/hebrew_search.dart';

void main() {
  String? found(String typed, String text, {bool partial = false}) {
    final m = HebrewSearchQuery(typed).findIn(
      HebrewSearchText(text),
      partial: partial,
    );
    return m == null ? null : text.substring(m.start, m.end);
  }

  test('vowels and full or defective spelling do not matter', () {
    expect(found('רועי', 'יְהֹוָה רֹעִי לֹא אֶחְסָר'), 'רֹעִי');
    expect(found('רעי', 'ה׳ רועי'), 'רועי');
    expect(found('תהלים', 'ספר תהילים'), 'תהילים');
    expect(found('קידוש', 'קַדֶּשׁ לִי'), 'קַדֶּשׁ');
    expect(found('קידוש', 'קדיש יתום'), isNull);
    expect(found('חיים', 'לְחַיִּים'), 'לְחַיִּים');
  });

  test('words are found after a prefix, but not inside another word', () {
    expect(found('מודים', 'וּמוֹדִים אֲנַחְנוּ'), 'וּמוֹדִים');
    expect(found('שלום', 'רוֹדֵף שָׁלוֹם'), 'שָׁלוֹם');
    expect(found('דים', 'מוֹדִים'), isNull);
  });

  test('several words follow each other; the last may be unfinished', () {
    expect(found('מודים אנח', 'מוֹדִים אֲנַֽחְנוּ לָךְ'), 'מוֹדִים אֲנַֽחְנוּ');
    expect(found('מודים לך', 'מוֹדִים אֲנַֽחְנוּ לָךְ'), isNull);
    expect(found('מלך', 'מַלְכֵּנוּ'), 'מַלְכֵּנוּ');
    expect(found('בכל', 'בְּכָל־יוֹם'), 'בְּכָל');
  });

  test('a last yod that the text spells without is found while typing', () {
    expect(found('תפי', 'תְּפִלָּה', partial: true), 'תְּפִלָּה');
    expect(found('גבו', 'גִּבֹּר'), isNull);
    expect(found('גבו', 'גִּבֹּר', partial: true), 'גִּבֹּר');
  });

  test('the Name may be typed in the everyday spellings', () {
    expect(found('ה׳ מלך', 'יְהֹוָה מֶלֶךְ'), 'יְהֹוָה מֶלֶךְ');
    expect(found("לה' הארץ", 'לַיהֹוָה הָאָרֶץ'), 'לַיהֹוָה הָאָרֶץ');
    expect(found('אלוקינו', 'אֱלֹהֵֽינוּ'), 'אֱלֹהֵֽינוּ');
    expect(found('אלקי', 'אֱלֹהֵי אַבְרָהָם'), 'אֱלֹהֵי');
  });

  test('a single letter is too short', () {
    expect(HebrewSearchQuery('א').isTooShort, isTrue);
    expect(HebrewSearchQuery(' ״ ').isTooShort, isTrue);
    expect(HebrewSearchQuery('אב').isTooShort, isFalse);
  });
}
