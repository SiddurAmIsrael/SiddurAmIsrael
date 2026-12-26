import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/domain/entities/assembled_segment.dart';
import 'package:siddur_am_israel_chai/domain/entities/prayer_search.dart';
import 'package:siddur_am_israel_chai/domain/entities/reading_position.dart';
import 'package:siddur_am_israel_chai/domain/services/service_time_resolver.dart';
import 'package:siddur_am_israel_chai/presentation/constants/prayer_sections.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/layout/page_width.dart';
import 'package:siddur_am_israel_chai/presentation/pages/compass/compass_screen.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/reading_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_theme.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/halachic_header.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/prayer_text_widget.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/reader_controls.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/section_progress.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/section_stepper.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/settings_reminder_banner.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/siddur_page.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/today_card.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/words_finder.dart';

// ── Group accordion config ────────────────────────────────────────────────────

// Group accordions that open by default (the user can still collapse them).
const _defaultOpenGroups = <String>{'tachanun'};

// Sub-accordions that open by default. Those absent here start collapsed.
const _subGroupDefaultOpen = <String>{};

// ── PrayerScreen ─────────────────────────────────────────────────────────────

class PrayerScreen extends ConsumerStatefulWidget {
  const PrayerScreen({
    super.key,
    required this.title,
    required this.contentProvider,
    this.service,
    this.onOpenSettings,
    this.openAt,
  });

  final String title;

  /// Opens at this place instead of at the beginning.
  final PrayerPlace? openAt;

  /// The daily service this screen shows, when applicable. Drives the
  /// prayer-time notes (Sof zman Shema/Tefila, tzeit/chatzot). Null for the
  /// Berachot screens, which get no time notes.
  final PrayerService? service;
  final FutureProvider<List<AssembledSegment>> contentProvider;
  final VoidCallback? onOpenSettings;

  @override
  ConsumerState<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends ConsumerState<PrayerScreen> {
  final ScrollController _scrollController = ScrollController();

  List<_ListItem>? _cachedItems;
  List<_NavEntry>? _cachedNavEntries;
  List<AssembledSegment>? _lastSegments;

  /// Where the reader is, for the stepper. A notifier rather than setState so
  /// scrolling never rebuilds the prayer text.
  final ValueNotifier<SectionProgress> _progress = ValueNotifier(
    SectionProgress.start,
  );

  /// Where the reader stopped last time, while it is still offered.
  PrayerPosition? _resume;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateProgress);
    final service = widget.service;
    if (service == null || widget.openAt != null) return;
    final saved = ref
        .read(readingRepositoryProvider)
        .prayerPosition(service.name);
    if (saved != null && saved.isWorthResuming(ref.read(readClockProvider)())) {
      _resume = saved;
    }
  }

  double get _fraction {
    final position = _scrollController.position;
    return position.maxScrollExtent <= 0
        ? 0
        : (position.pixels / position.maxScrollExtent).clamp(0.0, 1.0);
  }

  /// Remembers the place in a daily prayer; reaching the end forgets it.
  bool _onScrollEnd(ScrollEndNotification n) {
    final service = widget.service;
    // A look at a searched place does not move the reader's bookmark.
    if (service == null ||
        widget.openAt != null ||
        n.metrics.axis != Axis.vertical ||
        n.depth != 0) {
      return false;
    }
    final fraction = _fraction;
    if (_resume != null) {
      // A nudge at the top is not yet a new reading.
      if (fraction < PrayerPosition.started) return false;
      setState(() => _resume = null);
    }
    final index = _progress.value.index;
    ref
        .read(readingRepositoryProvider)
        .savePrayerPosition(
          service.name,
          fraction >= PrayerPosition.finished
              ? null
              : PrayerPosition(
                  section: index < 0 ? '' : _cachedNavEntries![index].label,
                  fraction: fraction,
                  savedAt: ref.read(readClockProvider)(),
                ),
        );
    return false;
  }

  void _continueReading() {
    final target = _resume!.fraction;
    setState(() => _resume = null);
    // Once the bar is gone the page has its full height again.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scrollController.animateTo(
        target * _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _progress.dispose();
    super.dispose();
  }

  void _updateCache(List<AssembledSegment> segments) {
    if (identical(segments, _lastSegments)) return;
    // Save scroll offset before the list rebuilds (e.g. after inline toggle).
    final savedOffset =
        _scrollController.hasClients &&
            _scrollController.position.hasContentDimensions
        ? _scrollController.offset
        : 0.0;
    final isFirst = _lastSegments == null;
    _lastSegments = segments;
    _cachedItems = _buildListItems(segments, widget.service, _target);
    if (isFirst && widget.openAt != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openAtPlace());
    }
    _cachedNavEntries = _buildNavEntries(_cachedItems!);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _updateProgress();
    });
    // Restore scroll position after layout so inline toggles don't jump.
    if (savedOffset > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients &&
            _scrollController.position.hasContentDimensions) {
          _scrollController.jumpTo(
            savedOffset.clamp(0.0, _scrollController.position.maxScrollExtent),
          );
        }
      });
    }
  }

  late final _target =
      widget.openAt == null ? null : _Target(widget.openAt!);

  /// Shows the searched words a little below the header.
  Future<void> _openAtPlace() async {
    final target = _target!;
    target.expand?.call();
    // An accordion first has to open, and the page to reach its full height.
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    final box = target.key.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached) return;
    _scrollController.jumpTo(
      offsetOfWords(
        box,
        target.place.words,
      ).clamp(0.0, _scrollController.position.maxScrollExtent),
    );
  }

  /// Scroll offset that brings [entry] right below the pinned header, or null
  /// while it sits inside a collapsed accordion.
  double? _offsetOf(_NavEntry entry) {
    final box = entry.key.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached) return null;
    return RenderAbstractViewport.of(box).getOffsetToReveal(box, 0.0).offset;
  }

  void _updateProgress() {
    final entries = _cachedNavEntries;
    if (entries == null || !_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (!position.hasContentDimensions) return;
    _progress.value = SectionProgress.resolve(
      sectionOffsets: [for (final e in entries) _offsetOf(e)],
      scrollOffset: position.pixels,
      maxScroll: position.maxScrollExtent,
    );
  }

  Future<void> _jumpTo(_NavEntry entry) async {
    final expand = entry.onBeforeScroll;
    if (expand != null) {
      expand();
      // Let the accordion finish opening so the target has its final offset.
      await Future<void>.delayed(const Duration(milliseconds: 350));
    }
    if (!mounted) return;
    final target = _offsetOf(entry);
    if (target == null) return;
    await _scrollController.animateTo(
      target.clamp(0.0, _scrollController.position.maxScrollExtent),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _showNavSheet() async {
    final entries = _cachedNavEntries;
    if (entries == null || entries.isEmpty) return;
    final chosen = await showModalBottomSheet<_NavEntry>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _NavSheet(
        title: ref.read(appStringsProvider).t('jump_to_section'),
        entries: entries,
      ),
    );
    if (chosen != null) await _jumpTo(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final prayerAsync = ref.watch(widget.contentProvider);
    if (prayerAsync.valueOrNull case final segments?) _updateCache(segments);
    final entries = _cachedNavEntries ?? const <_NavEntry>[];
    final strings = ref.watch(appStringsProvider);
    return Scaffold(
      backgroundColor: context.colors.background,
      // The AppShell already insets the status bar and the bottom navigation.
      body: Column(
        children: [
          SettingsReminderBanner(onOpenSettings: widget.onOpenSettings),
          Expanded(
            child: SiddurPage(
              child: NotificationListener<ScrollEndNotification>(
                onNotification: _onScrollEnd,
                child: CustomScrollView(
                  controller: _scrollController,
                  slivers: [
                    SliverAppBar(
                      pinned: true,
                      title: Text(widget.title),
                      actions: [
                        IconButton(
                          icon: const Icon(Icons.explore_outlined),
                          tooltip: strings.t('compass_tooltip'),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const CompassScreen(),
                            ),
                          ),
                        ),
                      ],
                      bottom: entries.length < 2
                          ? null
                          : SectionStepper(
                              labels: [for (final e in entries) e.label],
                              progress: _progress,
                              onSelected: (i) => _jumpTo(entries[i]),
                            ),
                    ),
                    SliverPadding(
                      padding: pageInsets(context),
                      sliver: SliverToBoxAdapter(
                        child: HalachicHeader(
                          isMaariv: widget.service == PrayerService.maariv,
                        ),
                      ),
                    ),
                    if (prayerAsync.valueOrNull case final segments?)
                      SliverPadding(
                        padding: pageInsets(context),
                        sliver: SliverToBoxAdapter(
                          child: TodayCard(
                            segments: segments,
                            service: widget.service,
                          ),
                        ),
                      ),
                    prayerAsync.when(
                      // Inline toggles change a watched provider → the prayer
                      // FutureProvider RELOADS (dependency change), not just
                      // refreshes. skipLoadingOnReload keeps the previous
                      // content visible so the SliverList is never replaced by
                      // the loading spinner — which is what reset scroll to top.
                      skipLoadingOnReload: true,
                      skipLoadingOnRefresh: true,
                      loading: () => SliverFillRemaining(
                        child: Center(
                          child: CircularProgressIndicator(
                            color: context.colors.primary,
                          ),
                        ),
                      ),
                      error: (err, _) => SliverFillRemaining(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              'שגיאה בטעינת התפילה\n$err',
                              textAlign: TextAlign.center,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(color: context.colors.error),
                            ),
                          ),
                        ),
                      ),
                      data: (_) {
                        final items = _cachedItems!;
                        // Truly eager: a Column inside SliverToBoxAdapter keeps
                        // EVERY child (and its nav GlobalKey) in the element
                        // tree at all times — unlike SliverList, which is lazy
                        // and only builds children near the viewport. This is
                        // required so Scrollable.ensureVisible can always reach
                        // any nav target accurately, regardless of distance.
                        return SliverToBoxAdapter(
                          child: Padding(
                            padding: pageInsets(context),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final item in items) item.build(context),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_resume case final resume? when prayerAsync.hasValue)
            _ResumeBar(
              label: resume.section.isEmpty
                  ? strings.t('resume_reading')
                  : strings
                        .t('resume_from')
                        .replaceFirst('{section}', resume.section),
              closeTooltip: strings.t('close'),
              onResume: _continueReading,
              onDismiss: () => setState(() => _resume = null),
            ),
          _ReaderToolbar(
            jumpLabel: strings.t('jump_to_section'),
            onJump: entries.isEmpty ? null : _showNavSheet,
            controller: _scrollController,
          ),
        ],
      ),
    );
  }
}

/// Offers to return to the place where the reader stopped.
class _ResumeBar extends StatelessWidget {
  const _ResumeBar({
    required this.label,
    required this.closeTooltip,
    required this.onResume,
    required this.onDismiss,
  });

  final String label;
  final String closeTooltip;
  final VoidCallback onResume;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.primary,
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onResume,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 8, 14),
                child: Row(
                  children: [
                    Icon(Icons.bookmark, color: colors.onPrimary, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        label,
                        style: TextStyle(
                          color: colors.onPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: closeTooltip,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(Icons.close, color: colors.onPrimary),
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}

/// Bar under the text with the section list and the text-size buttons. It
/// takes its own space so that no control ever covers the prayer.
class _ReaderToolbar extends StatelessWidget {
  const _ReaderToolbar({
    required this.jumpLabel,
    required this.onJump,
    required this.controller,
  });

  final ScrollController controller;

  final String jumpLabel;
  final VoidCallback? onJump;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: pageInsets(context, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4)),
      decoration: BoxDecoration(
        color: context.colors.background,
        border: Border(top: BorderSide(color: context.colors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: onJump == null
                ? const SizedBox.shrink()
                : Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: onJump,
                      icon: const Icon(Icons.format_list_bulleted),
                      label: Text(jumpLabel, overflow: TextOverflow.ellipsis),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        textStyle: const TextStyle(
                          fontFamily: AppTheme.uiFont,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
          ),
          ReaderControls(controller: controller),
        ],
      ),
    );
  }
}

// ── List item helpers ─────────────────────────────────────────────────────────

/// Walks the assembled segments and builds the list of UI items:
/// - Consecutive segments with the same non-empty groupId → one [_GroupItem].
/// - Everything else → individual [_SegmentItem].
///
/// [occurrenceCounts] is shared across all items so grouped children count
/// toward the global occurrence index.
List<_ListItem> _buildListItems(
  List<AssembledSegment> segments,
  PrayerService? service,
  _Target? target,
) {
  final items = <_ListItem>[];
  final counts = <String, int>{};
  final satisfiedGroups = <String>{};

  // Time notes are inserted right before their anchor segments: Shacharit shows
  // Sof-zman Shema/Tefila before Kriat Shema and the Amidah; Maariv shows the
  // tzeit/chatzot note before its Kriat Shema.
  var shemaNoteDone = false;
  var tefilaNoteDone = false;

  int i = 0;
  while (i < segments.length) {
    final seg = segments[i];
    final gid = seg.groupId;

    if (gid.isNotEmpty) {
      final grouped = <AssembledSegment>[];
      final groupStartIdx = items.length;
      while (i < segments.length && segments[i].groupId == gid) {
        grouped.add(segments[i]);
        i++;
      }
      final title = groupTitles[gid] ?? gid;
      items.add(
        _GroupItem(
          groupId: gid,
          title: title,
          segments: grouped,
          counts: counts,
          satisfiedGroups: satisfiedGroups,
          itemIndex: groupStartIdx,
          target: target,
          // totalItems placeholder — filled after full list is built
        ),
      );
    } else {
      if (!shemaNoteDone && seg.id == 'shema') {
        if (service == PrayerService.shacharit) {
          items.add(const _ZmanNoteItem(_ZmanNoteKind.shema));
          shemaNoteDone = true;
        } else if (service == PrayerService.maariv) {
          items.add(const _ZmanNoteItem(_ZmanNoteKind.maariv));
          shemaNoteDone = true;
        }
      } else if (service == PrayerService.shacharit &&
          !tefilaNoteDone &&
          seg.id == 'amidah_intro') {
        items.add(const _ZmanNoteItem(_ZmanNoteKind.tefila));
        tefilaNoteDone = true;
      }
      final occ = counts[seg.id] ?? 0;
      counts[seg.id] = occ + 1;
      final spec = findPrayerSection(seg.id, occ, satisfiedGroups);
      final isTarget = target?.isAt(seg.id, occ) ?? false;
      final key = isTarget
          ? target!.key
          : spec != null
          ? GlobalKey()
          : null;
      items.add(
        _SegmentItem(
          startsOpen: isTarget,
          segment: seg,
          navKey: key,
          navLabel: spec?.label,
          itemIndex: items.length,
        ),
      );
      i++;
    }
  }

  // Back-fill totalItems now that we know the full count.
  final total = items.length;
  for (final item in items) {
    if (item is _SegmentItem) item._totalItems = total;
    if (item is _GroupItem) item._totalItems = total;
  }
  return items;
}

List<_NavEntry> _buildNavEntries(List<_ListItem> items) {
  final entries = <_NavEntry>[];
  for (final item in items) {
    if (item is _SegmentItem) {
      final e = item.navEntry;
      if (e != null) entries.add(e);
    } else if (item is _GroupItem) {
      // Group item itself is NOT a nav entry; only its nav-anchor children are.
      entries.addAll(item.childNavEntries);
    }
  }
  return entries;
}

/// The searched place the prayer opens at.
class _Target {
  _Target(this.place);

  final PrayerPlace place;
  final GlobalKey key = GlobalKey();

  /// Opens the accordion the place is in.
  VoidCallback? expand;

  bool isAt(String segmentId, int occurrence) =>
      segmentId == place.segmentId && occurrence == place.occurrence;
}

// ── Abstract list item ────────────────────────────────────────────────────────

abstract class _ListItem {
  const _ListItem();
  Widget build(BuildContext context);
}

// ── Segment item ──────────────────────────────────────────────────────────────

class _SegmentItem extends _ListItem {
  _SegmentItem({
    required this.segment,
    required this.navKey,
    required this.navLabel,
    required this.itemIndex,
    this.startsOpen = false,
  });

  final AssembledSegment segment;
  final bool startsOpen;
  final GlobalKey? navKey;
  final String? navLabel;
  final int itemIndex;
  // Set after the full list is built.
  int _totalItems = 1;

  _NavEntry? get navEntry {
    final k = navKey;
    final l = navLabel;
    if (k == null || l == null) return null;
    return _NavEntry(
      label: l,
      key: k,
      itemIndex: itemIndex,
      totalItems: _totalItems,
    );
  }

  @override
  Widget build(BuildContext context) =>
      PrayerTextWidget(key: navKey, segment: segment, startsOpen: startsOpen);
}

// ── Prayer-time note item ─────────────────────────────────────────────────────

enum _ZmanNoteKind { shema, tefila, maariv }

class _ZmanNoteItem extends _ListItem {
  const _ZmanNoteItem(this.kind);
  final _ZmanNoteKind kind;

  @override
  Widget build(BuildContext context) => _ZmanNote(kind: kind);
}

/// A small, location-aware time note shown just before Kriat Shema. Appears
/// only inside its display window (Shacharit: from 1h before the זמן; Maariv
/// tzeit: from 30 min before sunset; Maariv chatzot: from 2h before chatzot,
/// replacing the tzeit line).
class _ZmanNote extends ConsumerWidget {
  const _ZmanNote({required this.kind});
  final _ZmanNoteKind kind;

  static String _hm(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(effectiveNowProvider);
    final lines = <_ZmanLine>[];

    switch (kind) {
      case _ZmanNoteKind.shema:
        final z = ref.watch(shacharitZmanimProvider).sofZmanShmaGra;
        if (z != null && !now.isBefore(z.subtract(const Duration(hours: 1)))) {
          lines.add(_ZmanLine('סוף זמן קריאת שמע בשעה ${_hm(z)}', 'זמן הגר״א'));
        }
      case _ZmanNoteKind.tefila:
        final z = ref.watch(shacharitZmanimProvider).sofZmanTfilaGra;
        if (z != null && !now.isBefore(z.subtract(const Duration(hours: 1)))) {
          lines.add(_ZmanLine('סוף זמן תפילה בשעה ${_hm(z)}', 'זמן הגר״א'));
        }
      case _ZmanNoteKind.maariv:
        // Mutually exclusive: from 2h before chatzot show chatzot; otherwise
        // from 30 min before sunset show tzeit.
        final zm = ref.watch(maarivZmanimProvider);
        final sunset = zm.sunset;
        final tzeit = zm.tzeit;
        final chatzot = zm.chatzotNight;
        if (chatzot != null &&
            !now.isBefore(chatzot.subtract(const Duration(hours: 2)))) {
          lines.add(_ZmanLine('חצות הלילה בשעה ${_hm(chatzot)}', null));
        } else if (sunset != null &&
            tzeit != null &&
            !now.isBefore(sunset.subtract(const Duration(minutes: 30)))) {
          lines.add(
            _ZmanLine(
              'צאת הכוכבים בשעה ${_hm(tzeit)}',
              ref.watch(isInIsraelProvider)
                  ? '18 דק׳ אחרי השקיעה'
                  : 'שלושה כוכבים בינוניים, 7.08 מעלות',
            ),
          );
        }
    }

    if (lines.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [for (final l in lines) l.build(context)],
      ),
    );
  }
}

class _ZmanLine {
  const _ZmanLine(this.main, this.qualifier);
  final String main;
  final String? qualifier;

  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 1),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: main,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w300,
              color: context.colors.prayerText,
            ),
          ),
          if (qualifier != null)
            TextSpan(
              text: '  ($qualifier)',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w300,
                color: context.colors.textSecondary,
              ),
            ),
        ],
      ),
      textAlign: TextAlign.right,
      textDirection: TextDirection.rtl,
    ),
  );
}

// ── Group item (accordion) ────────────────────────────────────────────────────

class _GroupItem extends _ListItem {
  _GroupItem({
    required this.groupId,
    required this.title,
    required this.segments,
    required Map<String, int> counts,
    required Set<String> satisfiedGroups,
    required this.itemIndex,
    this.target,
  }) : _key = GlobalKey(),
       _controller = ExpansibleController() {
    // Scan children for nav anchors; update the shared occurrence counter.
    final childKeys = <int, GlobalKey>{};
    final entries = <_NavEntry>[];

    for (var i = 0; i < segments.length; i++) {
      final seg = segments[i];
      final occ = counts[seg.id] ?? 0;
      counts[seg.id] = occ + 1;

      final isTarget = target?.isAt(seg.id, occ) ?? false;
      if (isTarget) {
        target!.expand = _controller.expand;
        childKeys[i] = target!.key;
      }
      final spec = findPrayerSection(seg.id, occ, satisfiedGroups);
      if (spec != null) {
        final key = isTarget ? target!.key : GlobalKey();
        childKeys[i] = key;
        entries.add(
          _NavEntry(
            label: spec.label,
            key: key,
            onBeforeScroll: _controller.expand,
            itemIndex: itemIndex, // group's position in the full list
            totalItems: _totalItems,
          ),
        );
      }
    }

    _childKeys = childKeys;
    _childNavEntries = entries;
  }

  final String groupId;
  final String title;
  final List<AssembledSegment> segments;
  final int itemIndex;
  final _Target? target;
  final GlobalKey _key;
  final ExpansibleController _controller;
  late final Map<int, GlobalKey> _childKeys;
  late final List<_NavEntry> _childNavEntries;
  // Set after the full list is built.
  int _totalItems = 1;

  List<_NavEntry> get childNavEntries => _childNavEntries;

  @override
  Widget build(BuildContext context) => _GroupAccordion(
    key: _key,
    groupId: groupId,
    title: title,
    segments: segments,
    controller: _controller,
    childKeys: _childKeys,
    targetKey: target?.key,
  );
}

// ── Group accordion widget ────────────────────────────────────────────────────

class _GroupAccordion extends ConsumerStatefulWidget {
  const _GroupAccordion({
    super.key,
    required this.groupId,
    required this.title,
    required this.segments,
    required this.controller,
    required this.childKeys,
    this.targetKey,
  });

  final String groupId;
  final String title;
  final List<AssembledSegment> segments;
  final ExpansibleController controller;
  final Map<int, GlobalKey> childKeys;
  final GlobalKey? targetKey;

  @override
  ConsumerState<_GroupAccordion> createState() => _GroupAccordionState();
}

class _GroupAccordionState extends ConsumerState<_GroupAccordion> {
  late bool _expanded;

  // Persist key for the group's open/closed state (distinct from segment IDs).
  String get _persistKey => 'group:${widget.groupId}';

  @override
  void initState() {
    super.initState();
    // Default-open groups start expanded; the user can still collapse them.
    final defaultOpen = _defaultOpenGroups.contains(widget.groupId);
    _expanded =
        defaultOpen || ref.read(expandedSegmentsProvider).contains(_persistKey);
  }

  @override
  Widget build(BuildContext context) {
    // Group titles scale with the prayer-text font factor, like segment labels.
    final factor = ref.watch(fontSizeFactorProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: context.colors.border),
        ),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            showTrailingIcon: false,
            controller: widget.controller,
            tilePadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 4,
            ),
            childrenPadding: EdgeInsets.zero,
            initiallyExpanded: _expanded,
            shape: const Border(),
            collapsedShape: const Border(),
            onExpansionChanged: (v) {
              setState(() => _expanded = v);
              final saved = ref
                  .read(expandedSegmentsProvider)
                  .contains(_persistKey);
              if (v != saved) {
                ref.read(expandedSegmentsProvider.notifier).toggle(_persistKey);
              }
            },
            title: Directionality(
              textDirection: TextDirection.rtl,
              child: Row(
                children: [
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    color: context.colors.primary,
                    size: 20 * factor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: TextStyle(
                        color: context.colors.primary,
                        fontSize: 14 * factor,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  // No hint text — the arrow icon already signals tappability.
                ],
              ),
            ),
            children: _buildChildren(),
          ),
        ),
      ),
    );
  }

  bool _hasTarget(List<GlobalKey?> keys) =>
      widget.targetKey != null && keys.contains(widget.targetKey);

  /// Builds the group's children, coalescing consecutive segments that share a
  /// non-empty subGroupId into a single nested accordion (e.g. vidui inside
  /// tachanun). Plain segments render as individual [PrayerTextWidget]s.
  List<Widget> _buildChildren() {
    final segs = widget.segments;
    final out = <Widget>[];
    var i = 0;
    while (i < segs.length) {
      final sub = segs[i].subGroupId;
      if (sub.isNotEmpty) {
        final run = <AssembledSegment>[];
        final keys = <GlobalKey?>[];
        while (i < segs.length && segs[i].subGroupId == sub) {
          run.add(segs[i]);
          keys.add(widget.childKeys[i]);
          i++;
        }
        out.add(
          _SubGroupAccordion(
            subGroupId: sub,
            segments: run,
            keys: keys,
            startsOpen: _hasTarget(keys),
          ),
        );
      } else {
        final key = widget.childKeys[i];
        out.add(
          PrayerTextWidget(
            key: key,
            segment: segs[i],
            startsOpen: _hasTarget([key]),
          ),
        );
        i++;
      }
    }
    return out;
  }
}

// ── Nested sub-group accordion ────────────────────────────────────────────────
// A second-level accordion rendered INSIDE a group accordion (e.g. the
// "וידוי וי״ג מידות" block inside the open "תחנון" group). Title from
// [subGroupTitles]; default open/closed from [_subGroupDefaultOpen]; open
// state persisted under a 'subgroup:<id>' key.

class _SubGroupAccordion extends ConsumerStatefulWidget {
  const _SubGroupAccordion({
    required this.subGroupId,
    required this.segments,
    required this.keys,
    required this.startsOpen,
  });

  final String subGroupId;
  final List<AssembledSegment> segments;

  /// One for each segment that is jumped to.
  final List<GlobalKey?> keys;
  final bool startsOpen;

  @override
  ConsumerState<_SubGroupAccordion> createState() => _SubGroupAccordionState();
}

class _SubGroupAccordionState extends ConsumerState<_SubGroupAccordion> {
  late bool _expanded;

  String get _persistKey => 'subgroup:${widget.subGroupId}';

  @override
  void initState() {
    super.initState();
    final defaultOpen =
        widget.startsOpen || _subGroupDefaultOpen.contains(widget.subGroupId);
    _expanded =
        defaultOpen || ref.read(expandedSegmentsProvider).contains(_persistKey);
  }

  @override
  Widget build(BuildContext context) {
    final factor = ref.watch(fontSizeFactorProvider);
    final title = subGroupTitles[widget.subGroupId] ?? widget.subGroupId;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          showTrailingIcon: false,
          tilePadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          childrenPadding: EdgeInsets.zero,
          initiallyExpanded: _expanded,
          shape: const Border(),
          collapsedShape: const Border(),
          onExpansionChanged: (v) {
            setState(() => _expanded = v);
            final saved = ref
                .read(expandedSegmentsProvider)
                .contains(_persistKey);
            if (v != saved) {
              ref.read(expandedSegmentsProvider.notifier).toggle(_persistKey);
            }
          },
          title: Directionality(
            textDirection: TextDirection.rtl,
            child: Row(
              children: [
                Icon(
                  _expanded ? Icons.expand_less : Icons.expand_more,
                  color: context.colors.primary,
                  size: 18 * factor,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: context.colors.primary,
                      fontSize: 13 * factor,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          children: [
            for (final (i, seg) in widget.segments.indexed)
              PrayerTextWidget(
                key: widget.keys[i],
                segment: seg,
                startsOpen: widget.startsOpen,
              ),
          ],
        ),
      ),
    );
  }
}

// ── Navigation entry ──────────────────────────────────────────────────────────

class _NavEntry {
  const _NavEntry({
    required this.label,
    required this.key,
    this.onBeforeScroll,
    this.itemIndex = 0,
    this.totalItems = 1,
  });

  final String label;
  final GlobalKey key;

  /// Called before scrolling (e.g., to expand an accordion). The nav sheet
  /// waits 350 ms after the call to allow the animation to complete.
  final VoidCallback? onBeforeScroll;

  /// Position of this item in the full assembled list — used for fallback
  /// scroll estimation when the widget is off-screen.
  final int itemIndex;
  final int totalItems;
}

// ── Navigation sheet ──────────────────────────────────────────────────────────

class _NavSheet extends StatelessWidget {
  const _NavSheet({required this.title, required this.entries});

  final String title;
  final List<_NavEntry> entries;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.55,
      minChildSize: 0.3,
      maxChildSize: 0.9,
      expand: false,
      builder: (_, sheetScroll) => Container(
        decoration: BoxDecoration(
          color: context.colors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 10, bottom: 4),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: context.colors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.format_list_bulleted,
                    color: context.colors.primary,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: TextStyle(
                      color: context.colors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 20,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                    color: context.colors.textSecondary,
                    iconSize: 20,
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: context.colors.border),
            Expanded(
              child: ListView.separated(
                controller: sheetScroll,
                itemCount: entries.length,
                separatorBuilder: (_, __) =>
                    Divider(height: 1, color: context.colors.divider),
                itemBuilder: (ctx, i) {
                  final entry = entries[i];
                  return InkWell(
                    onTap: () => Navigator.pop(context, entry),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.chevron_right,
                            color: context.colors.primary,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              entry.label,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                color: context.colors.textPrimary,
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
