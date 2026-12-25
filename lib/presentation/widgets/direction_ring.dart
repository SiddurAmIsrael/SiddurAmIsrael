import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';

/// A ring that closes when the device points at Har HaBayit.
///
/// The fixed circle at the top is the way the device points; the badge with
/// the Beit HaMikdash sits at [angle] degrees from it. The arc between them is
/// what is left to turn.
class DirectionRing extends StatelessWidget {
  const DirectionRing({
    super.key,
    required this.size,
    required this.angle,
    required this.facing,
    required this.degreesLabel,
    required this.sideLabel,
    required this.facingLabel,
  });

  final double size;

  /// Signed degrees to the target: positive is clockwise, to the right.
  final double angle;
  final bool facing;
  final String degreesLabel;
  final String sideLabel;
  final String facingLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: facing,
      label: facing ? facingLabel : '$degreesLabel $sideLabel',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: facing ? 1 : 0),
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
          builder: (context, closed, child) => CustomPaint(
            painter: _RingPainter(
              angle: angle,
              closed: closed,
              track: context.colors.surface,
              remaining: context.colors.ringRemaining,
              solid: context.colors.primary,
              page: context.colors.background,
            ),
            child: child,
          ),
          child: Center(
            child: SizedBox(
              width: size * 0.62,
              height: size * 0.56,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: facing ? _arrived(context) : _remaining(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _remaining(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          degreesLabel,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontSize: 72,
            height: 1,
            fontWeight: FontWeight.w800,
            color: context.colors.primary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Text(
          sideLabel,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: context.colors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _arrived(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(
          size: const Size(110, 116),
          painter: _MikdashPainter(
            color: context.colors.primary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          facingLabel,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: context.colors.primary,
          ),
        ),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.angle,
    required this.closed,
    required this.track,
    required this.remaining,
    required this.solid,
    required this.page,
  });

  final double angle;

  /// 0 while turning, 1 once the ring has closed.
  final double closed;
  final Color track;
  final Color remaining;
  final Color solid;
  final Color page;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final width = size.width * 0.075;
    final badge = size.width * 0.095;
    final radius = size.width / 2 - badge;
    final circle = Rect.fromCircle(center: center, radius: radius);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(
        center, radius, stroke..color = Color.lerp(track, solid, closed)!);
    if (closed < 1) {
      canvas.drawArc(
        circle,
        -math.pi / 2,
        angle * math.pi / 180,
        false,
        stroke..color = Color.lerp(remaining, solid, closed)!,
      );
    }

    // The way the device points.
    final top = center.translate(0, -radius);
    canvas
      ..drawCircle(top, width * 0.72, Paint()..color = solid)
      ..drawCircle(top, width * 0.48, Paint()..color = page);

    final direction = angle * math.pi / 180 - math.pi / 2;
    final at = center + Offset.fromDirection(direction, radius);
    canvas
      ..drawCircle(at, badge, Paint()..color = page)
      ..drawCircle(at, badge * 0.88, Paint()..color = solid);
    final icon = badge * 1.02;
    canvas.save();
    canvas.translate(at.dx - icon / 2, at.dy - icon * 0.53);
    _MikdashPainter(color: page)
        .paint(canvas, Size(icon, icon * 1.055));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.angle != angle ||
      old.closed != closed ||
      old.solid != solid ||
      old.page != page ||
      old.track != track;
}

/// The front of the Beit HaMikdash: battlements, four pillars and the gate.
class _MikdashPainter extends CustomPainter {
  const _MikdashPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 46 × 48.5 grid.
    canvas.save();
    canvas.scale(size.width / 46, size.height / 48.5);
    final fill = Paint()..color = color;
    void box(double x, double y, double w, double h) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), fill);

    for (final x in [3.0, 14.0, 28.0, 39.0]) {
      box(x, 0, 4, 5);
    }
    box(3, 4.5, 40, 5);
    box(5, 11.5, 36, 3);
    for (final x in [7.0, 13.5, 28.5, 35.0]) {
      box(x, 16, 4, 24);
    }
    canvas.drawPath(
      Path()
        ..moveTo(19.4, 40)
        ..lineTo(19.4, 27)
        ..arcToPoint(const Offset(26.6, 27),
            radius: const Radius.elliptical(3.6, 4.5))
        ..lineTo(26.6, 40)
        ..close(),
      fill,
    );
    box(3, 40, 40, 3.5);
    box(0, 45, 46, 3.5);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MikdashPainter old) => old.color != color;
}
