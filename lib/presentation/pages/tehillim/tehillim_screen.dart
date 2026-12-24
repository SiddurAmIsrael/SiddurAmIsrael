import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/core/utils/hebrew_formatter.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/pages/tehillim/tehillim_reader_screen.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/tehillim_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';

/// Today's portions of Tehillim, and every chapter by number.
class TehillimScreen extends ConsumerWidget {
  const TehillimScreen({super.key});

  static void _open(BuildContext context, String title, TehillimPortion p) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TehillimReaderScreen(title: title, portion: p),
    ));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final date = ref.watch(hebrewDateProvider);
    final month = ref.watch(tehillimOfMonthDayProvider);
    final week = ref.watch(tehillimOfWeekdayProvider);
    final book = ref.watch(tehillimBookProvider).valueOrNull;

    final monthDay = '${HebrewFormatter.toHebrewNumeral(date.day)} '
        '${HebrewFormatter.monthName(date.month)}';
    final weekday = HebrewFormatter.dayOfWeekName(date.dayOfWeek);

    return Scaffold(
      appBar: AppBar(title: Text(s.t('tab_tehillim'))),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            sliver: SliverList.list(children: [
              _PortionCard(
                caption: s.t('tehillim_month'),
                title: monthDay,
                portion: month,
                isPrimary: true,
                onTap: () => _open(context, monthDay, month),
              ),
              const SizedBox(height: 12),
              _PortionCard(
                caption: s.t('tehillim_week'),
                title: weekday,
                portion: week,
                onTap: () => _open(context, weekday, week),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 24, 0, 12),
                child: Text(
                  s.t('tehillim_chapters'),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ]),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 72,
                mainAxisExtent: 52,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              itemCount: TehillimBook.chapterCount,
              itemBuilder: (context, i) => _ChapterCell(
                chapter: i + 1,
                onTap: () => _open(
                  context,
                  s.t('tab_tehillim'),
                  TehillimPortion([TehillimPassage(i + 1)]),
                ),
              ),
            ),
          ),
          if (book != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  '${book.source} (${book.license}). ${book.changes}.',
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PortionCard extends StatelessWidget {
  const _PortionCard({
    required this.caption,
    required this.title,
    required this.portion,
    required this.onTap,
    this.isPrimary = false,
  });

  final String caption;
  final String title;
  final TehillimPortion portion;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final ink = isPrimary ? Colors.white : AppColors.primary;
    return Material(
      color: isPrimary ? AppColors.primary : AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(caption, style: TextStyle(color: ink, fontSize: 16)),
              Text(
                title,
                style: TextStyle(
                  color: ink,
                  fontSize: 26,
                  height: 1.25,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                tehillimPortionLabel(portion),
                textDirection: TextDirection.rtl,
                style: TextStyle(color: ink, fontSize: 16),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChapterCell extends StatelessWidget {
  const _ChapterCell({required this.chapter, required this.onTap});

  final int chapter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                HebrewFormatter.toHebrewNumeral(chapter),
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
