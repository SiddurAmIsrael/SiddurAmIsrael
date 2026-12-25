import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/rich_prayer_text.dart';

void main() {
  const base = TextStyle(fontSize: 20);
  final styles = PrayerTextStyles.of(base, AppColors.light);
  List<TextSpan> parse(String text) => parsePrayerText(text, styles);

  test("today's words take the seasonal colour, also when bold", () {
    final spans = parse('א<today>ב<b>ג</b></today>ד');
    expect(spans.map((s) => s.text), ['א', 'ב', 'ג', 'ד']);
    expect(spans[0].style!.color, isNull);
    expect(spans[1].style!.color, AppColors.light.seasonal);
    expect(spans[2].style!.color, AppColors.light.seasonal);
    expect(spans[2].style!.fontWeight, FontWeight.bold);
    expect(spans[3].style!.color, isNull);
  });

  test("an instruction inside today's words stays an instruction", () {
    final spans = parse('<today><rubric>הוראה</rubric>טקסט</today>');
    expect(spans[0].style!.color, AppColors.light.rubric);
    expect(spans[1].style!.color, AppColors.light.seasonal);
  });

  test('empty input returns empty list', () {
    expect(parse(''), isEmpty);
  });

  test('no tags → single span with base style', () {
    final spans = parse('שלום עולם');
    expect(spans, hasLength(1));
    expect(spans[0].text, 'שלום עולם');
    expect(spans[0].style, base);
  });

  test('single <b>...</b> emits 3 spans (pre / bold / post)', () {
    final spans = parse('היום <b>אנא</b> בכח');
    expect(spans, hasLength(3));
    expect(spans[0].text, 'היום ');
    expect(spans[0].style!.fontWeight, isNot(FontWeight.bold));
    expect(spans[1].text, 'אנא');
    expect(spans[1].style!.fontWeight, FontWeight.bold);
    expect(spans[2].text, ' בכח');
    expect(spans[2].style!.fontWeight, isNot(FontWeight.bold));
  });

  test('bold span inherits base style fontSize', () {
    final spans = parse('<b>אלהים</b>');
    expect(spans, hasLength(1));
    expect(spans[0].style!.fontSize, 20);
    expect(spans[0].style!.fontWeight, FontWeight.bold);
  });

  test('multiple <b>...</b> tags are each bolded', () {
    final spans = parse('<b>א</b>בג<b>ד</b>הו');
    expect(spans, hasLength(4));
    expect(spans[0].text, 'א'); expect(spans[0].style!.fontWeight, FontWeight.bold);
    expect(spans[1].text, 'בג');
    expect(spans[2].text, 'ד'); expect(spans[2].style!.fontWeight, FontWeight.bold);
    expect(spans[3].text, 'הו');
  });

  test('bold-only text (no surrounding text) emits single bold span', () {
    final spans = parse('<b>קדוש</b>');
    expect(spans, hasLength(1));
    expect(spans[0].text, 'קדוש');
    expect(spans[0].style!.fontWeight, FontWeight.bold);
  });

  test('Hebrew with niqqud inside <b>...</b> is preserved', () {
    final spans = parse('<b>אֱלֹהִים</b> יְחָנֵּנוּ');
    expect(spans[0].text, 'אֱלֹהִים');
    expect(spans[0].style!.fontWeight, FontWeight.bold);
    expect(spans[1].text, ' יְחָנֵּנוּ');
  });

  test('parenthetical "(...)" inside <b> stays atomic', () {
    final spans = parse('סוף: <b>(אב"ג ית"ץ)</b>');
    expect(spans, hasLength(2));
    expect(spans[1].text, '(אב"ג ית"ץ)');
    expect(spans[1].style!.fontWeight, FontWeight.bold);
  });
}
