import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/core/utils/hebrew_formatter.dart';
import 'package:siddur_am_israel_chai/domain/entities/assembled_segment.dart';
import 'package:siddur_am_israel_chai/domain/entities/prayer_search.dart';
import 'package:siddur_am_israel_chai/domain/services/service_time_resolver.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/layout/page_width.dart';
import 'package:siddur_am_israel_chai/presentation/pages/compass/compass_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/prayers/prayer_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/settings/yahrzeits_screen.dart';
import 'package:siddur_am_israel_chai/presentation/providers/calendar_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/day_timeline_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/reading_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/day_timeline_view.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/halachic_header.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/menu_tile.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/search_button.dart';

FutureProvider<List<AssembledSegment>> _providerFor(PrayerService s) =>
    switch (s) {
      PrayerService.shacharit => shacharitProvider,
      PrayerService.mincha => minchaProvider,
      PrayerService.maariv => maarivProvider,
    };

/// Builds the reading screen for [service], wrapped RTL so the Hebrew prayer
/// text always renders right-to-left regardless of the interface language.
Widget buildPrayerReader(
  PrayerService service,
  String title, {
  VoidCallback? onOpenSettings,
  PrayerPlace? openAt,
}) =>
    Directionality(
      textDirection: TextDirection.rtl,
      child: PrayerScreen(
        title: title,
        service: service,
        contentProvider: _providerFor(service),
        onOpenSettings: onOpenSettings,
        openAt: openAt,
      ),
    );

/// Home of the "תפילות" tab: today's zmanim as a timeline, with the three
/// services placed on it and the current one highlighted.
class PrayerMenuScreen extends ConsumerWidget {
  const PrayerMenuScreen({super.key, this.onOpenSettings});

  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);

    return Scaffold(
      backgroundColor: context.colors.background,
      body: SingleChildScrollView(
        padding: pageInsets(context, padding: const EdgeInsets.fromLTRB(24, 16, 24, 24)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(strings: s),
            const DayBadges(padding: EdgeInsets.only(top: 10)),
            for (final y in ref.watch(yahrzeitsTodayProvider))
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: MenuTile(
                  title: y.name,
                  subtitle: s.t('yahrzeit_today'),
                  icon: Icons.local_fire_department_outlined,
                  onTap: () => openYahrzeitTehillim(context, ref, y),
                ),
              ),
            const SizedBox(height: 16),
            DayTimelineView(
              timeline: ref.watch(dayTimelineProvider),
              strings: s,
              onOpenService: (service) => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => buildPrayerReader(
                    service,
                    s.t(service.name),
                    onOpenSettings: onOpenSettings,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.strings});

  final AppStrings strings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = HebrewFormatter.formatFullDate(ref.watch(hebrewDateProvider));
    final city = ref.watch(effectiveCityProvider).name;
    final nusach = strings.t('nusach_prefix').replaceFirst(
        '{nusach}', strings.t('nusach_${ref.watch(nusachProvider)}'));

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                date,
                style: TextStyle(
                  fontSize: 23,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: context.colors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$city · $nusach',
                style: TextStyle(
                  fontSize: 16,
                  color: context.colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        const SearchButton.filled(),
        const SizedBox(width: 8),
        IconButton.filled(
          style: IconButton.styleFrom(
            backgroundColor: context.colors.surface,
            foregroundColor: context.colors.primary,
            minimumSize: const Size(48, 48),
          ),
          icon: const Icon(Icons.explore_outlined),
          tooltip: strings.t('compass_tooltip'),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const CompassScreen()),
          ),
        ),
      ],
    );
  }
}
