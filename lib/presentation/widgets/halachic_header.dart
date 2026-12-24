import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/core/utils/hebrew_formatter.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/flag_badge.dart';

/// The Hebrew date, nusach and special-day badges at the top of a prayer.
class HalachicHeader extends ConsumerWidget {
  const HalachicHeader({super.key, this.isMaariv = false});

  /// Maariv shows the date it opens ("אור ל…"), matching its text.
  final bool isMaariv;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = HebrewFormatter.formatFullDate(ref
        .watch(isMaariv ? maarivHebrewDateProvider : hebrewDateProvider));
    final date = isMaariv ? 'אור ל$day' : day;
    final nusach = HebrewFormatter.nusachName(ref.watch(nusachProvider));

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '$date · נוסח $nusach',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 16,
              ),
            ),
            DayBadges(
              padding: const EdgeInsets.only(top: 8),
              isMaariv: isMaariv,
            ),
          ],
        ),
      ),
    );
  }
}

/// Badges for the special days in effect; takes no space on an ordinary day.
class DayBadges extends ConsumerWidget {
  const DayBadges({
    super.key,
    this.padding = EdgeInsets.zero,
    this.isMaariv = false,
  });

  final EdgeInsets padding;
  final bool isMaariv;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flags = ref
        .watch(isMaariv ? maarivContextProvider : userContextProvider)
        .activeFlags
        .where(FlagBadge.isDisplayWorthy);
    if (flags.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: padding,
      child: Wrap(
        runSpacing: 6,
        children: [for (final f in flags) FlagBadge(flag: f)],
      ),
    );
  }
}
