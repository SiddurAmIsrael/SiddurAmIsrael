import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The font size at which every one of [labels] stays on one line in the
/// bottom bar. One size for all of them, so the bar looks even.
///
/// [style] is that of the selected tab, the widest one.
double tabLabelSize({
  required List<String> labels,
  required TextStyle style,
  required double barWidth,
  required TextScaler textScaler,
}) {
  final slot = barWidth / labels.length - 4;
  var widest = 0.0;
  for (final label in labels) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
      maxLines: 1,
    )..layout();
    widest = math.max(widest, painter.width);
    painter.dispose();
  }
  return widest <= slot ? style.fontSize! : style.fontSize! * slot / widest;
}
