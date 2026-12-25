import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/domain/entities/assembled_segment.dart';
import 'package:siddur_am_israel_chai/domain/entities/day_flags.dart';
import 'package:siddur_am_israel_chai/domain/entities/no_tachanun_reason.dart';
import 'package:siddur_am_israel_chai/domain/services/service_time_resolver.dart';
import 'package:siddur_am_israel_chai/domain/services/today_summary.dart';
import 'package:siddur_am_israel_chai/presentation/constants/today_labels.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';

/// "היום בתפילה: …" — what this prayer has today that an ordinary weekday
/// does not. Takes no space when there is nothing to say.
class TodayCard extends ConsumerWidget {
  const TodayCard({super.key, required this.segments, required this.service});

  final List<AssembledSegment> segments;
  final PrayerService? service;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flags = ref.watch(serviceContextProvider(service)).activeFlags;
    final changes = const TodaySummary().of(
      segments,
      activeFlags: flags,
      isTachanunService: service == PrayerService.shacharit ||
          service == PrayerService.mincha,
    );
    if (changes.isEmpty) return const SizedBox.shrink();
    final colors = context.colors;
    String label(TodayChange change) => change == TodayChange.noTachanun
        ? noTachanunLabel(
            NoTachanunReason.among(flags),
            isEve: flags.contains(DayFlag.noTachanunEve),
          )
        : todayChangeLabel(change);

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colors.seasonalSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            const TextSpan(
              text: 'היום בתפילה: ',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            TextSpan(text: changes.map(label).join(' · ')),
          ],
        ),
        textDirection: TextDirection.rtl,
        style: TextStyle(fontSize: 17, height: 1.35, color: colors.seasonal),
      ),
    );
  }
}
