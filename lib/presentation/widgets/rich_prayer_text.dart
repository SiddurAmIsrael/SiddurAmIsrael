import 'package:flutter/material.dart';

import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/siddur_page.dart';

/// How each part of a prayer looks.
class PrayerTextStyles {
  const PrayerTextStyles({
    required this.body,
    required this.label,
    required this.rubric,
    required this.today,
    required this.opening,
    required this.first,
  });

  /// Derives every style from the prayer's [body] style and the palette.
  factory PrayerTextStyles.of(TextStyle body, AppColors colors) {
    final size = body.fontSize ?? 22;
    return PrayerTextStyles(
      body: body,
      label: TextStyle(
        fontSize: size * (14.0 / 22.0),
        color: colors.primary,
        fontWeight: FontWeight.w700,
        height: body.height,
      ),
      rubric: TextStyle(
        fontSize: size * 0.65,
        color: colors.rubric,
        height: body.height,
      ),
      today: body.copyWith(color: colors.seasonal),
      opening: TextStyle(
        fontSize: size * 1.7,
        fontWeight: FontWeight.w700,
        height: 1,
      ),
      first: TextStyle(fontSize: size * 1.1, fontWeight: FontWeight.w700),
    );
  }

  final TextStyle body;
  final TextStyle label;
  final TextStyle rubric;
  final TextStyle today;

  /// Laid over the style of the words around them.
  final TextStyle opening;
  final TextStyle first;
}

/// Turns prayer text with markup into styled spans.
///
///   `<b>`      bold, in the prayer font (Omer highlights)
///   `<label>`  section or aliyah marker
///   `<rubric>` instruction
///   `<opening>` the large word that opens a section, in the siddur design
///   `<first>`  first word of a verse or passage, in the siddur design
///   `<today>`  words said only because of today's date; may hold the others
List<TextSpan> parsePrayerText(String text, PrayerTextStyles styles) {
  final spans = <TextSpan>[];
  var cursor = 0;
  for (final m in _today.allMatches(text)) {
    spans
      ..addAll(_parse(text.substring(cursor, m.start), styles, styles.body))
      ..addAll(_parse(m.group(1)!, styles, styles.today));
    cursor = m.end;
  }
  return spans..addAll(_parse(text.substring(cursor), styles, styles.body));
}

final _today = RegExp('<today>(.*?)</today>', dotAll: true);
final _tag = RegExp(r'<(b|label|rubric|opening|first)>(.*?)</\1>', dotAll: true);

List<TextSpan> _parse(String text, PrayerTextStyles styles, TextStyle body) {
  final spans = <TextSpan>[];
  var cursor = 0;
  for (final m in _tag.allMatches(text)) {
    if (m.start > cursor) {
      spans.add(TextSpan(text: text.substring(cursor, m.start), style: body));
    }
    spans.add(TextSpan(
      text: m.group(2),
      style: switch (m.group(1)) {
        'b' => body.copyWith(fontWeight: FontWeight.bold),
        'label' => styles.label,
        'opening' => body.merge(styles.opening),
        'first' => body.merge(styles.first),
        _ => styles.rubric,
      },
    ));
    cursor = m.end;
  }
  if (cursor < text.length) {
    spans.add(TextSpan(text: text.substring(cursor), style: body));
  }
  return spans;
}

/// Renders [text] right-to-left with its markup styled.
class RichPrayerText extends StatelessWidget {
  const RichPrayerText({
    super.key,
    required this.text,
    required this.style,
    this.isCentred = false,
    this.hasCentredEnd = false,
  });

  final String text;
  final TextStyle style;

  /// Whether every line stands in the middle, or only the last one.
  final bool isCentred;
  final bool hasCentredEnd;

  @override
  Widget build(BuildContext context) {
    final span = TextSpan(
      children: parsePrayerText(
        text,
        PrayerTextStyles.of(style, context.colors),
      ),
    );
    if (hasCentredEnd) {
      return CentredEndText(
        text: TextSpan(
          style: DefaultTextStyle.of(context).style,
          children: [span],
        ),
        textScaler: MediaQuery.textScalerOf(context),
      );
    }
    return Text.rich(
      span,
      textDirection: TextDirection.rtl,
      textAlign: isCentred ? TextAlign.center : TextAlign.justify,
    );
  }
}
