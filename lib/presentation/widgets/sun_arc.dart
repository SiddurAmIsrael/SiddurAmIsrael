import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:siddur_am_israel_chai/core/utils/time_formatter.dart';
import 'package:siddur_am_israel_chai/domain/entities/day_timeline.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';

/// The sun's path over the day with sunrise, midday and sunset below it. While
/// the sun is up today it shows its position and the time left until sunset;
/// for any other day it shows the length of the day.
class SunArc extends StatelessWidget {
  const SunArc({
    super.key,
    required this.sun,
    required this.now,
    required this.strings,
  });

  final SunTimes sun;

  /// The current time when the shown day is today, else null.
  final DateTime? now;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final now = this.now;
    final progress = now == null ? null : sun.progress(now);
    final shown = progress == null || now == null
        ? sun.dayLength
        : sun.sunset!.difference(now);

    return Column(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: AspectRatio(
            aspectRatio: 2.55,
            child: CustomPaint(
              painter: _ArcPainter(
                colors: context.colors,
                progress: progress,
                // The day runs in reading direction.
                isRtl: Directionality.of(context) == TextDirection.rtl,
              ),
              child: shown == null
                  ? null
                  : Align(
                      alignment: const Alignment(0, 0.7),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            strings.t(progress == null
                                ? 'day_length'
                                : 'until_sunset'),
                            textScaler: TextScaler.noScaling,
                            style: TextStyle(
                              fontSize: 15,
                              color: context.colors.textSecondary,
                            ),
                          ),
                          Text(
                            TimeFormatter.duration(shown),
                            textScaler: TextScaler.noScaling,
                            style: TextStyle(
                              fontSize: 34,
                              height: 1.1,
                              fontWeight: FontWeight.w800,
                              color: context.colors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _time(context, ZmanKind.sunrise, sun.sunrise, CrossAxisAlignment.start),
            _time(context, ZmanKind.chatzot, sun.chatzot, CrossAxisAlignment.center),
            _time(context, ZmanKind.sunset, sun.sunset, CrossAxisAlignment.end),
          ],
        ),
      ],
    );
  }

  Widget _time(BuildContext context, ZmanKind kind, DateTime? time, CrossAxisAlignment align) =>
      Expanded(
        child: Column(
          crossAxisAlignment: align,
          children: [
            Text(
              TimeFormatter.hm(time),
              style: TextStyle(
                fontSize: 22,
                height: 1.2,
                fontWeight: FontWeight.w800,
                color: context.colors.primary,
              ),
            ),
            Text(
              strings.t('zman_${kind.name}'),
              style: TextStyle(
                fontSize: 15,
                color: context.colors.textSecondary,
              ),
            ),
          ],
        ),
      );
}

class _ArcPainter extends CustomPainter {
  const _ArcPainter({
    required this.colors,
    required this.progress,
    required this.isRtl,
  });

  final AppColors colors;
  final double? progress;
  final bool isRtl;

  static const double _inset = 14;

  @override
  void paint(Canvas canvas, Size size) {
    final horizon = size.height - 4;
    final center = Offset(size.width / 2, horizon);
    final radiusX = size.width / 2 - _inset;
    final radiusY = horizon - _inset;
    final oval = Rect.fromCenter(
      center: center,
      width: radiusX * 2,
      height: radiusY * 2,
    );

    Paint stroke(Color color, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width
      ..color = color;

    canvas.drawArc(oval, math.pi, math.pi, false, stroke(colors.border, 4));
    canvas.drawLine(Offset(0, horizon), Offset(size.width, horizon),
        stroke(colors.border, 2));

    final done = progress;
    if (done == null) return;
    // Canvas angles run clockwise from the right-hand end of the horizon.
    final start = isRtl ? 0.0 : math.pi;
    final sweep = (isRtl ? -math.pi : math.pi) * done;
    canvas.drawArc(oval, start, sweep, false, stroke(colors.primary, 4));

    final sun = center +
        Offset(radiusX * math.cos(start + sweep),
            radiusY * math.sin(start + sweep));
    canvas
      ..drawCircle(sun, 13, Paint()..color = colors.background)
      ..drawCircle(sun, 9, Paint()..color = colors.primary);
  }

  @override
  bool shouldRepaint(_ArcPainter old) =>
      old.colors != colors ||
      old.progress != progress ||
      old.isRtl != isRtl;
}
