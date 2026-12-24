import 'package:flutter/material.dart';

import 'package:siddur_am_israel_chai/domain/entities/day_flags.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';

class FlagBadge extends StatelessWidget {
  const FlagBadge({super.key, required this.flag});

  final String flag;

  static const _badges = <String, String>{
    DayFlag.roshChodesh: 'ראש חודש',
    DayFlag.asaretYemeiTeshuva: 'עשי״ת',
    DayFlag.chanukah: 'חנוכה',
    DayFlag.purim: 'פורים',
    DayFlag.shushanPurim: 'שושן פורים',
    DayFlag.fastDay: 'תענית',
    DayFlag.erevYomKippur: 'ערב יוה״כ',
    DayFlag.yomKippur: 'יוה״כ',
    DayFlag.cholHamoedPesach: 'חוה״מ פסח',
    DayFlag.cholHamoedSukkot: 'חוה״מ סוכות',
    DayFlag.hoshanahRaba: 'הו״ר',
  };

  static bool isDisplayWorthy(String flag) => _badges.containsKey(flag);

  @override
  Widget build(BuildContext context) {
    final label = _badges[flag];
    if (label == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: context.colors.primary,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
        textDirection: TextDirection.rtl,
      ),
    );
  }
}
