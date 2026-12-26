import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/core/utils/geo_bearing.dart';
import 'package:siddur_am_israel_chai/core/utils/heading_smoother.dart';
import 'package:siddur_am_israel_chai/domain/entities/city.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/layout/page_width.dart';
import 'package:siddur_am_israel_chai/presentation/providers/compass_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/direction_ring.dart';

/// The prayer-direction compass: a ring whose open part shows how far, and to
/// which side, Har HaBayit still is. Turning toward it closes the ring. There
/// is deliberately no north marker.
class CompassScreen extends ConsumerWidget {
  const CompassScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final locationAsync = ref.watch(compassLocationProvider);
    final headingAsync = ref.watch(headingProvider);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: context.colors.background,
        appBar: AppBar(
          title: Text(s.t('compass_title')),
        ),
        body: locationAsync.when(
          loading: () => const _Spinner(),
          error: (_, __) => _NoSensor(s: s),
          data: (city) {
            final bearing = bearingToHarHabayit(city.latitude, city.longitude);
            return headingAsync.when(
              loading: () => const _Spinner(),
              error: (_, __) => _NoSensor(s: s),
              data: (heading) => heading == null
                  ? _NoSensor(s: s)
                  : _CompassView(
                      heading: heading,
                      bearing: bearing,
                      city: city,
                      s: s,
                    ),
            );
          },
        ),
      ),
    );
  }
}

class _CompassView extends StatefulWidget {
  const _CompassView({
    required this.heading,
    required this.bearing,
    required this.city,
    required this.s,
  });

  final double heading;
  final double bearing;
  final City city;
  final AppStrings s;

  @override
  State<_CompassView> createState() => _CompassViewState();
}

class _CompassViewState extends State<_CompassView>
    with SingleTickerProviderStateMixin {
  final _smoother = HeadingSmoother();
  final _facing = FacingDetector();
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  /// Angle of Har HaBayit relative to the device's forward ("up") direction.
  double get _target => widget.bearing - widget.heading;

  @override
  void initState() {
    super.initState();
    _smoother.advance(_target, Duration.zero);
    _facing.update(_smoother.angle);
    _ticker = createTicker((elapsed) {
      final before = _smoother.angle;
      _smoother.advance(_target, elapsed - _last);
      _last = elapsed;
      final flipped = _facing.update(_smoother.angle);
      if (flipped || _smoother.angle != before) setState(() {});
    })
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final city = widget.city;
    final off = shortestTurn(0, _smoother.angle);
    final km = distanceKmToHarHabayit(city.latitude, city.longitude);

    return LayoutBuilder(
      builder: (context, box) {
        final ring = math.min(
            hasTwoColumns(context) ? 420.0 : 320.0, math.min(box.maxWidth - 56, box.maxHeight * 0.55));
        return SingleChildScrollView(
          padding: pageInsets(context, padding: const EdgeInsets.fromLTRB(20, 24, 20, 24)),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight - 48),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                DirectionRing(
                  size: ring,
                  angle: off,
                  facing: _facing.isFacing,
                  degreesLabel: '${off.abs().round()}°',
                  sideLabel: s.t(off < 0 ? 'compass_left' : 'compass_right'),
                  facingLabel: s.t('compass_facing'),
                ),
                const SizedBox(height: 28),
                _SteadyMessage(
                  facing: _facing.isFacing,
                  facingText: s.t('compass_ready'),
                  turningText: s.t('compass_instruction'),
                ),
                const SizedBox(height: 28),
                _LocationCard(
                  title: '${city.name} · '
                      '${s.t('compass_distance').replaceFirst('{km}', km.toStringAsFixed(km < 10 ? 1 : 0))}',
                  note: city.id == 'gps'
                      ? s.t('compass_note_gps')
                      : s
                          .t('compass_note_city')
                          .replaceFirst('{city}', city.name),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The line under the ring. Both messages are laid out, so the longer one sets
/// the height and nothing on the page moves when the message changes.
class _SteadyMessage extends StatelessWidget {
  const _SteadyMessage({
    required this.facing,
    required this.facingText,
    required this.turningText,
  });

  final bool facing;
  final String facingText;
  final String turningText;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        for (final forFacing in [false, true])
          Visibility.maintain(
            visible: forFacing == facing,
            child: Text(
              forFacing ? facingText : turningText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                height: 1.35,
                fontWeight: forFacing ? FontWeight.w800 : FontWeight.w600,
                color:
                    forFacing ? context.colors.textPrimary : context.colors.textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({required this.title, required this.note});

  final String title;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: context.colors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            note,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: context.colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) => Center(
        child: CircularProgressIndicator(color: context.colors.primary),
      );
}

class _NoSensor extends StatelessWidget {
  const _NoSensor({required this.s});

  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.explore_off, size: 64, color: context.colors.textSecondary),
            const SizedBox(height: 16),
            Text(
              s.t('compass_no_sensor'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: context.colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
