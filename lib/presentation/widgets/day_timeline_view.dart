import 'package:flutter/material.dart';

import 'package:siddur_am_israel_chai/core/utils/time_formatter.dart';
import 'package:siddur_am_israel_chai/domain/entities/day_timeline.dart';
import 'package:siddur_am_israel_chai/domain/services/service_time_resolver.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';

/// Interface-string key of a zman's name.
String zmanLabelKey(ZmanKind kind) => 'zman_${kind.name}';

IconData _serviceIcon(PrayerService service) => switch (service) {
  PrayerService.shacharit => Icons.wb_sunny_outlined,
  PrayerService.mincha => Icons.wb_twilight,
  PrayerService.maariv => Icons.nightlight_outlined,
};

/// The day as a vertical line: zmanim as dots, prayer services as cards.
class DayTimelineView extends StatelessWidget {
  const DayTimelineView({
    super.key,
    required this.timeline,
    required this.strings,
    required this.onOpenService,
  });

  final DayTimeline timeline;
  final AppStrings strings;
  final ValueChanged<PrayerService> onOpenService;

  static const double _timeWidth = 56;
  static const double _railWidth = 32;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        PositionedDirectional(
          start: _timeWidth + _railWidth / 2 - 1,
          top: 18,
          bottom: 36,
          child: SizedBox(
            width: 2,
            child: ColoredBox(color: context.colors.border),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final entry in timeline.entries)
              switch (entry) {
                ZmanMark() => _ZmanRow(
                  mark: entry,
                  label: strings.t(zmanLabelKey(entry.kind)),
                ),
                ServiceMark() => Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: _timeWidth + _railWidth,
                    top: 6,
                    bottom: 6,
                  ),
                  child: _ServiceCard(
                    mark: entry,
                    timeline: timeline,
                    strings: strings,
                    onTap: () => onOpenService(entry.service),
                  ),
                ),
              },
          ],
        ),
      ],
    );
  }
}

class _ZmanRow extends StatelessWidget {
  const _ZmanRow({required this.mark, required this.label});

  final ZmanMark mark;
  final String label;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: 16, color: context.colors.textSecondary);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 32),
      child: Row(
        children: [
          SizedBox(
            width: DayTimelineView._timeWidth,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                TimeFormatter.hm(mark.time),
                style: style.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          SizedBox(
            width: DayTimelineView._railWidth,
            child: Center(
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: mark.isPast
                      ? context.colors.primary
                      : context.colors.background,
                  border: Border.all(color: context.colors.primary, width: 2),
                ),
              ),
            ),
          ),
          Expanded(child: Text(label, style: style)),
        ],
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.mark,
    required this.timeline,
    required this.strings,
    required this.onTap,
  });

  final ServiceMark mark;
  final DayTimeline timeline;
  final AppStrings strings;
  final VoidCallback onTap;

  String get _boundaryText {
    final time = mark.time;
    if (time == null) return '';
    final key = mark.service == PrayerService.maariv
        ? 'from_time'
        : 'until_time';
    return strings.t(key).replaceFirst('{time}', TimeFormatter.hm(time));
  }

  String _remainingText(PrayerWindow window) {
    final left = window.remaining(timeline.now);
    final hasHours = left.inHours > 0;
    return strings
        .t(hasHours ? 'left_hours' : 'left_minutes')
        .replaceFirst(
          '{duration}',
          hasHours ? TimeFormatter.duration(left) : '${left.inMinutes}',
        )
        .replaceFirst('{event}', strings.t(zmanLabelKey(window.endKind)));
  }

  @override
  Widget build(BuildContext context) {
    final isCurrent = mark.service == timeline.current;
    final window = isCurrent ? timeline.window : null;
    final ink = isCurrent ? context.colors.onPrimary : context.colors.primary;

    return Material(
      color: isCurrent ? context.colors.primary : context.colors.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 18,
            vertical: isCurrent ? 18 : 12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    _serviceIcon(mark.service),
                    color: ink,
                    size: isCurrent ? 30 : 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    // Large system text pushes the time below the name.
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          strings.t(mark.service.name),
                          style: TextStyle(
                            color: ink,
                            fontSize: isCurrent ? 34 : 24,
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (isCurrent)
                          _NowBadge(strings.t('now_badge'))
                        else
                          Text(
                            _boundaryText,
                            // The page is right-to-left in every language; the words are not.
                            textDirection: strings.language.direction,
                            textAlign: TextAlign.right,
                            style: TextStyle(color: ink, fontSize: 16),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (window != null) ...[
                const SizedBox(height: 12),
                ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: window.progress(timeline.now),
                    minHeight: 6,
                    color: context.colors.onPrimary,
                    backgroundColor: context.colors.onPrimaryTrack,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _remainingText(window),
                  // The page is right-to-left in every language; the words are not.
                  textDirection: strings.language.direction,
                  textAlign: TextAlign.right,
                  style: TextStyle(color: ink, fontSize: 16),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NowBadge extends StatelessWidget {
  const _NowBadge(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: context.colors.onPrimary,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: context.colors.primary,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
