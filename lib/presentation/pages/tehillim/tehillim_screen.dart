import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/core/utils/hebrew_formatter.dart';
import 'package:siddur_am_israel_chai/domain/entities/reading_position.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim_progress.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/layout/page_width.dart';
import 'package:siddur_am_israel_chai/presentation/pages/berachot/berachot_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/tehillim/tehillim_names_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/tehillim/tehillim_reader_screen.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/reading_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/tehillim_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/menu_tile.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/search_button.dart';

/// Today's portions of Tehillim, special selections, the round in progress and
/// every chapter by number.
class TehillimScreen extends ConsumerWidget {
  const TehillimScreen({super.key});

  static void _open(BuildContext context, String title, TehillimPortion p) =>
      _push(context, TehillimReaderScreen(title: title, portion: p));

  static void _push(BuildContext context, Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final date = ref.watch(hebrewDateProvider);
    final month = ref.watch(tehillimOfMonthDayProvider);
    final week = ref.watch(tehillimOfWeekdayProvider);
    final book = ref.watch(tehillimBookProvider).valueOrNull;
    final bookmark = ref.watch(tehillimBookmarkProvider);
    final progress = ref.watch(tehillimProgressProvider);

    final monthDay = '${HebrewFormatter.toHebrewNumeral(date.day)} '
        '${HebrewFormatter.monthName(date.month)}';
    final weekday = HebrewFormatter.dayOfWeekName(date.dayOfWeek);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('tab_tehillim')),
        actions: const [SearchButton()],
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: pageInsets(context, padding: const EdgeInsets.fromLTRB(20, 8, 20, 0), width: widePage),
            sliver: SliverList.list(children: [
              if (bookmark != null) ...[
                MenuTile(
                  title: s.t('tehillim_resume'),
                  subtitle: _placeOf(bookmark),
                  icon: Icons.bookmark,
                  onTap: () => _push(
                    context,
                    TehillimReaderScreen(
                      title: bookmark.title,
                      portion: bookmark.portion,
                      startAt: bookmark.index,
                      openingId: bookmark.openingId,
                      closingId: bookmark.closingId,
                    ),
                  ),
                ),
                const SizedBox(height: 7),
              ],
              TileColumns(rowGap: 12, children: [
              _PortionCard(
                caption: s.t('tehillim_month'),
                title: monthDay,
                portion: month,
                isPrimary: true,
                onTap: () => _open(context, monthDay, month),
              ),
              _PortionCard(
                caption: s.t('tehillim_week'),
                title: weekday,
                portion: week,
                onTap: () => _open(context, weekday, week),
              ),
              ]),
              const SizedBox(height: 7),
              TileColumns(children: [
              MenuTile(
                title: s.t('tehillim_names'),
                subtitle: s.t('tehillim_names_sub'),
                icon: Icons.favorite_outline,
                onTap: () => _push(context, const TehillimNamesScreen()),
              ),
              MenuTile(
                title: s.t('tikkun_haklali'),
                subtitle: s.t('tikkun_haklali_sub'),
                icon: Icons.auto_stories_outlined,
                onTap: () => _push(
                  context,
                  TehillimReaderScreen(
                    title: s.t('tikkun_haklali'),
                    portion:
                        ref.read(tehillimSelectionsProvider).tikkunHaklali,
                    openingId: 'tikkun_haklali_opening',
                    closingId: 'tikkun_haklali_closing',
                  ),
                ),
              ),
              for (final id in const ['tehillim_before', 'tehillim_after'])
                MenuTile(
                  title: s.t(id),
                  icon: Icons.menu_book_outlined,
                  onTap: () =>
                      openPrayer(context, s.t(id), commonPrayerProvider(id)),
                ),
              ]),
              MenuHeading(s.t('tehillim_chapters')),
              _Round(
                progress: progress,
                strings: s,
                onRestart: () =>
                    ref.read(tehillimProgressProvider.notifier).restart(),
              ),
            ]),
          ),
          SliverPadding(
            padding: pageInsets(context, padding: const EdgeInsets.symmetric(horizontal: 20), width: widePage),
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
                isRead: progress.read.contains(i + 1),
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
                padding: pageInsets(context, padding: const EdgeInsets.all(20), width: widePage),
                child: Text(
                  '${book.source} (${book.license}). ${book.changes}.',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontSize: 14,
                    color: context.colors.textSecondary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// "כ״ג אייר · פרק ק״ח"; a single chapter needs no title.
String _placeOf(TehillimBookmark bookmark) => [
      if (bookmark.portion.passages.length > 1) bookmark.title,
      tehillimPassageLabel(bookmark.passage),
    ].join(' · ');

/// How much of the book was read in this round.
class _Round extends StatelessWidget {
  const _Round({
    required this.progress,
    required this.strings,
    required this.onRestart,
  });

  final TehillimProgress progress;
  final AppStrings strings;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = TextStyle(fontSize: 16, color: colors.textSecondary);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  strings
                      .t('tehillim_progress')
                      .replaceFirst('{read}', '${progress.read.length}')
                      .replaceFirst('{all}', '${TehillimBook.chapterCount}'),
                  // The page is right to left; "9 of 150" is not.
                  textDirection: strings.language.direction,
                  textAlign: TextAlign.right,
                  style: style,
                ),
              ),
              if (progress.read.isNotEmpty)
                TextButton(
                  onPressed: onRestart,
                  child: Text(strings.t('tehillim_restart')),
                ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress.fraction,
              minHeight: 8,
              color: colors.primary,
              backgroundColor: colors.surface,
            ),
          ),
          if (progress.completed > 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                strings
                    .t('tehillim_completed')
                    .replaceFirst('{count}', '${progress.completed}'),
                style: style,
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
    final ink = isPrimary ? context.colors.onPrimary : context.colors.primary;
    return Material(
      color: isPrimary ? context.colors.primary : context.colors.surface,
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
  const _ChapterCell({
    required this.chapter,
    required this.isRead,
    required this.onTap,
  });

  final int chapter;
  final bool isRead;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: isRead ? colors.primary : colors.surface,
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
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: isRead ? colors.onPrimary : colors.primary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
