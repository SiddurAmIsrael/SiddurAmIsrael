import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/core/utils/hebrew_formatter.dart';
import 'package:siddur_am_israel_chai/domain/entities/page_design.dart';
import 'package:siddur_am_israel_chai/domain/entities/assembled_segment.dart';
import 'package:siddur_am_israel_chai/domain/entities/reading_position.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim_progress.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/layout/page_width.dart';
import 'package:siddur_am_israel_chai/presentation/pages/berachot/berachot_screen.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/reading_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/tehillim_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_theme.dart';
import 'package:siddur_am_israel_chai/presentation/theme/prayer_font.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/prayer_text_widget.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/reader_controls.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/siddur_page.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/words_finder.dart';

/// Psalm 119 has eight verses for each letter of the alphabet.
const _alphabeticPsalm = 119;
const _versesPerLetter = 8;

String _letterOf(int verse) =>
    'אבגדהוזחטיכלמנסעפצקרשת'[(verse - 1) ~/ _versesPerLetter];

/// "פרק כ״ג" or, within Psalm 119, "פרק קי״ט, א–ל".
String tehillimPassageLabel(TehillimPassage p) {
  final chapter = 'פרק ${HebrewFormatter.toHebrewNumeral(p.chapter)}';
  final isWhole = p.fromVerse == 1 && p.toVerse == null;
  if (isWhole || p.chapter != _alphabeticPsalm) return chapter;
  final from = _letterOf(p.fromVerse);
  final to = p.toVerse == null ? 'ת' : _letterOf(p.toVerse!);
  return from == to ? '$chapter, $from' : '$chapter, $from–$to';
}

/// "פרקים א׳–ט׳" for a run of chapters, else the label of its passage.
String tehillimPortionLabel(TehillimPortion portion) {
  String n(int chapter) => HebrewFormatter.toHebrewNumeral(chapter);
  final first = portion.first;
  final last = portion.last;
  return first.chapter == last.chapter
      // The stanzas of a name have no run of letters to tell.
      ? tehillimPassageLabel(
          portion.passages.length == 1
              ? first
              : TehillimPassage(first.chapter),
        )
      : 'פרקים ${n(first.chapter)}–${n(last.chapter)}';
}

/// Reads one [TehillimPortion]. A single chapter can be paged to its
/// neighbours; anything longer scrolls as a whole. The place is remembered,
/// and the end of the portion marks its chapters as read.
class TehillimReaderScreen extends ConsumerStatefulWidget {
  const TehillimReaderScreen({
    super.key,
    required this.title,
    required this.portion,
    this.startAt = 0,
    this.folded = const [],
    this.openingId,
    this.closingId,
    this.openAtWords = '',
  });

  /// Opens where these words stand in the first passage.
  final String openAtWords;

  final String title;
  final TehillimPortion portion;

  /// The passage to open on.
  final int startAt;

  /// Passages some say before the portion, shown only once they are opened.
  final List<TehillimPassage> folded;

  /// Templates of prayers shown before and after the psalms.
  final String? openingId;
  final String? closingId;

  @override
  ConsumerState<TehillimReaderScreen> createState() =>
      _TehillimReaderScreenState();
}

class _TehillimReaderScreenState extends ConsumerState<TehillimReaderScreen> {
  late TehillimPortion _portion = widget.portion;
  late int _start = widget.startAt;
  late int _shown = widget.startAt;
  late List<GlobalKey> _keys;

  /// Layout grows from here in both directions, so the list opens exactly on
  /// [_start] while the passages before it stay reachable by scrolling up.
  final _center = GlobalKey();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _resetKeys();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _bookmark();
      if (widget.openAtWords.isNotEmpty) _openAtWords();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _openAtWords() async {
    await ref.read(tehillimBookProvider.future);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || !_scroll.hasClients) return;
    final box = _keys.first.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached) return;
    _scroll.jumpTo(
      offsetOfWords(
        box,
        widget.openAtWords,
      ).clamp(0.0, _scroll.position.maxScrollExtent),
    );
  }

  void _resetKeys() =>
      _keys = List.generate(_portion.passages.length, (_) => GlobalKey());

  bool get _isSingleChapter =>
      _portion == TehillimPortion([TehillimPassage(_portion.first.chapter)]);

  void _go(int chapter) {
    setState(() {
      _portion = TehillimPortion([TehillimPassage(chapter)]);
      _start = _shown = 0;
      _resetKeys();
    });
    _bookmark();
  }

  bool get _isUnfolded => _portion != widget.portion;

  void _toggleFolded() {
    setState(() {
      _portion = _isUnfolded
          ? widget.portion
          : TehillimPortion([...widget.folded, ...widget.portion.passages]);
      _start = _shown = 0;
      _resetKeys();
    });
    _bookmark();
  }

  void _bookmark() {
    if (!mounted) return;
    ref.read(tehillimBookmarkProvider.notifier).set(TehillimBookmark(
          title: widget.title,
          portion: _portion,
          index: _shown,
          openingId: widget.openingId,
          closingId: widget.closingId,
        ));
  }

  /// Remembers the passage at the top of the screen.
  bool _onScrollEnd(ScrollEndNotification n) {
    // The passages reach their final place only in the coming layout.
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateShown());
    return false;
  }

  void _updateShown() {
    if (!mounted) return;
    for (final (i, key) in _keys.indexed) {
      final box = key.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached) continue;
      final viewport = RenderAbstractViewport.of(box);
      final bottom = box
          .localToGlobal(Offset(0, box.size.height), ancestor: viewport)
          .dy;
      if (bottom <= 40) continue;
      if (i != _shown) {
        _shown = i;
        _bookmark();
      }
      break;
    }
  }

  Future<void> _toggleRead(Set<int> chapters, bool isRead) async {
    final progress = ref.read(tehillimProgressProvider.notifier);
    if (isRead) {
      progress.unmark(chapters);
      return;
    }
    final finishedBook = progress.mark(chapters);
    ref.read(tehillimBookmarkProvider.notifier).set(null);
    if (!finishedBook) return;
    final s = ref.read(appStringsProvider);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.t('tehillim_finished_title')),
        content: Text(s.t('tehillim_finished_body')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(s.t('close')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    final book = ref.watch(tehillimBookProvider);
    final chapter = _portion.first.chapter;

    Widget pageButton(String tooltip, IconData icon, int target) => IconButton(
          tooltip: tooltip,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: Icon(icon),
          onPressed: target >= 1 && target <= TehillimBook.chapterCount
              ? () => _go(target)
              : null,
        );

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Expanded(
            child: book.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(child: Text(s.t('tehillim_error'))),
              data: (b) => NotificationListener<ScrollEndNotification>(
                onNotification: _onScrollEnd,
                child: SiddurPage(child: _text(b, s)),
              ),
            ),
          ),
          Container(
            padding: pageInsets(context, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6)),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: context.colors.border)),
            ),
            child: Row(
              children: [
                if (_isSingleChapter) ...[
                  // Both icons mirror in RTL.
                  pageButton(s.t('tehillim_previous'), Icons.arrow_back,
                      chapter - 1),
                  pageButton(s.t('tehillim_next'), Icons.arrow_forward,
                      chapter + 1),
                ],
                const Spacer(),
                ReaderControls(controller: _scroll),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _text(TehillimBook book, AppStrings s) {
    final passages = _portion.passages;
    Widget passage(int i) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _Passage(
            key: _keys[i],
            passage: passages[i],
            book: book,
            showsChapter:
                i == 0 || passages[i - 1].chapter != passages[i].chapter,
          ),
        );
    final opening = widget.openingId;
    final closing = widget.closingId;
    final before = [
      if (opening != null) _Prayer(opening),
      if (widget.folded.isNotEmpty)
        _FoldedTile(
          title: s
              .t('tehillim_customary')
              .replaceFirst('{count}', '${widget.folded.length}'),
          isOpen: _isUnfolded,
          onTap: _toggleFolded,
        ),
      for (var i = 0; i < _start; i++) passage(i),
    ];
    final opensOnPrayer = _start == 0;
    final after = [
      if (opensOnPrayer) ...before,
      for (var i = _start; i < passages.length; i++) passage(i),
      if (closing != null) _Prayer(closing),
      _end(s),
    ];

    return CustomScrollView(
      // A new chapter opens at its top.
      key: ValueKey(_portion),
      controller: _scroll,
      center: _center,
      slivers: [
        // Slivers before the centre are laid out upwards.
        if (!opensOnPrayer)
          SliverPadding(
            padding: pageInsets(context),
            sliver: SliverList.builder(
              itemCount: before.length,
              itemBuilder: (_, i) => before[before.length - 1 - i],
            ),
          ),
        SliverPadding(
          key: _center,
          padding: pageInsets(context),
          sliver: SliverList.builder(
            itemCount: after.length,
            itemBuilder: (_, i) => after[i],
          ),
        ),
      ],
    );
  }

  Widget _end(AppStrings s) {
    final colors = context.colors;
    final chapters = TehillimProgress.chaptersOf(_portion);
    final isRead = ref.watch(tehillimProgressProvider).hasRead(chapters);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (chapters.isNotEmpty)
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 52),
                textStyle: const TextStyle(
                    fontFamily: AppTheme.uiFont,
                    fontSize: 18, fontWeight: FontWeight.w700),
                backgroundColor: isRead ? colors.surface : colors.primary,
                foregroundColor: isRead ? colors.primary : colors.onPrimary,
              ),
              icon: Icon(isRead ? Icons.check_circle : Icons.check),
              label:
                  Text(s.t(isRead ? 'tehillim_read' : 'tehillim_mark_read')),
              onPressed: () => _toggleRead(chapters, isRead),
            ),
          if (widget.closingId == null)
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 48),
                textStyle: const TextStyle(
                    fontFamily: AppTheme.uiFont,
                    fontSize: 17, fontWeight: FontWeight.w700),
              ),
              onPressed: () => openPrayer(
                context,
                s.t('tehillim_after'),
                commonPrayerProvider('tehillim_after'),
              ),
              child: Text(s.t('tehillim_after')),
            ),
        ],
      ),
    );
  }
}

/// Opens and closes the passages that are not shown at first.
class _FoldedTile extends ConsumerWidget {
  const _FoldedTile({
    required this.title,
    required this.isOpen,
    required this.onTap,
  });

  final String title;
  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Semantics(
        button: true,
        expanded: isOpen,
        child: Material(
          color: colors.surface,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Directionality(
              textDirection: ref.watch(appLanguageEnumProvider).direction,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: colors.primary,
                        ),
                      ),
                    ),
                    Icon(
                      isOpen ? Icons.expand_less : Icons.expand_more,
                      color: colors.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A prayer said before or after the psalms.
class _Prayer extends ConsumerWidget {
  const _Prayer(this.templateId);

  final String templateId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final segment
              in ref.watch(commonPrayerProvider(templateId)).valueOrNull ??
                  const <AssembledSegment>[])
            PrayerTextWidget(segment: segment),
        ],
      );
}

class _Passage extends ConsumerWidget {
  const _Passage({
    super.key,
    required this.passage,
    required this.book,
    required this.showsChapter,
  });

  final TehillimPassage passage;
  final TehillimBook book;

  /// False inside a run of stanzas of the same psalm.
  final bool showsChapter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final factor = ref.watch(fontSizeFactorProvider);
    final font = ref.watch(prayerFontInUseProvider);
    final names = ref.watch(divineNamesProvider);
    final isSiddur = ref.watch(pageDesignProvider) == PageDesign.siddur;
    final verses = [
      for (final (number, text) in book.versesOf(passage))
        (number, font.write(names.write(text))),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showsChapter && isSiddur)
          Padding(
            padding: const EdgeInsets.only(top: 18, bottom: 6),
            child: SiddurHeading(
              'פרק ${HebrewFormatter.toHebrewNumeral(passage.chapter)}',
              fontFamily: font.family,
              size: 27 * factor,
              color: context.colors.prayerText,
            ),
          )
        else if (showsChapter)
          _Heading(
            'פרק ${HebrewFormatter.toHebrewNumeral(passage.chapter)}',
            size: 20 * factor,
          ),
        if (passage.chapter == _alphabeticPsalm)
          for (var i = 0; i < verses.length; i += _versesPerLetter) ...[
            _Heading(_letterOf(verses[i].$1), size: 18 * factor),
            _verses(context, verses.skip(i).take(_versesPerLetter).toList(),
                factor, font),
          ]
        else
          _verses(context, verses, factor, font,
              opens: isSiddur && showsChapter),
      ],
    );
  }

  Widget _verses(BuildContext context, List<(int, String)> verses,
      double factor, PrayerFont font,
      {bool opens = false}) {
    return Text.rich(
      TextSpan(children: [
        for (final (i, (number, text)) in verses.indexed) ...[
          TextSpan(
            text: '${HebrewFormatter.toHebrewNumeral(number)} ',
            style: TextStyle(
              fontSize: 14 * factor,
              color: context.colors.textSecondary,
            ),
          ),
          if (opens && i == 0) ...[
            TextSpan(
              text: text.split(' ').first,
              style: TextStyle(
                fontSize: 22 * factor * 1.7,
                fontWeight: FontWeight.w700,
                height: 1,
              ),
            ),
            TextSpan(text: text.substring(text.split(' ').first.length)),
          ] else
            TextSpan(text: text),
          if (i < verses.length - 1) const TextSpan(text: '\n'),
        ],
      ]),
      textDirection: TextDirection.rtl,
      style: TextStyle(
        fontFamily: font.family,
        fontSize: 22 * factor,
        height: 1.6,
        color: context.colors.prayerText,
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, {required this.size});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 6),
        child: Text(
          text,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w800,
            color: context.colors.primary,
          ),
        ),
      );
}
