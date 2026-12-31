import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/core/utils/hebrew_formatter.dart';
import 'package:siddur_am_israel_chai/core/utils/hebrew_search.dart';
import 'package:siddur_am_israel_chai/domain/entities/assembled_segment.dart';
import 'package:siddur_am_israel_chai/domain/entities/prayer_search.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim.dart';
import 'package:siddur_am_israel_chai/domain/services/service_time_resolver.dart';
import 'package:siddur_am_israel_chai/presentation/constants/search_titles.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_locale.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/layout/page_width.dart';
import 'package:siddur_am_israel_chai/presentation/pages/berachot/berachot_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/prayers/prayer_menu_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/search/passage_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/tehillim/tehillim_reader_screen.dart';
import 'package:siddur_am_israel_chai/presentation/providers/avot_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/berachot_catalog.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/reading_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/search_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/theme/prayer_font.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/day_timeline_view.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/menu_tile.dart';

/// Looks for a prayer, a blessing, words in them, or a psalm.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

/// How many passages are shown before the rest is asked for.
const _firstPassages = 6;

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _typed = TextEditingController();
  bool _showsAll = false;

  @override
  void initState() {
    super.initState();
    _typed.addListener(_onTyped);
  }

  String _last = '';

  void _onTyped() {
    if (_typed.text == _last) return;
    setState(() {
      _last = _typed.text;
      _showsAll = false;
    });
  }

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  void _use(String words) {
    _typed.text = words;
    FocusScope.of(context).unfocus();
  }

  void _push(Widget screen) {
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    final search = ref.watch(prayerSearchProvider);
    final colors = context.colors;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        toolbarHeight: 72,
        title: Padding(
          padding: const EdgeInsetsDirectional.only(end: 16),
          child: TextField(
            controller: _typed,
            autofocus: true,
            textInputAction: TextInputAction.search,
            style: TextStyle(fontSize: 19, color: colors.textPrimary),
            decoration: InputDecoration(
              hintText: s.t('search_hint'),
              hintStyle: TextStyle(fontSize: 18, color: colors.textSecondary),
              prefixIcon: Icon(Icons.search, color: colors.primary),
              suffixIcon: _last.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: s.t('search_clear'),
                      onPressed: _typed.clear,
                    ),
              enabledBorder: _border(colors.border, 1),
              focusedBorder: _border(colors.primary, 2),
            ),
          ),
        ),
      ),
      body: search.when(
        loading: () =>
            Center(child: CircularProgressIndicator(color: colors.primary)),
        error: (e, _) => Center(child: Text('$e')),
        data: (search) => _last.trim().isEmpty
            ? _Suggestions(title: s.t('search_suggestions'), onChosen: _use)
            : _results(s, search.find(_last)),
      ),
    );
  }

  static OutlineInputBorder _border(Color color, double width) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );

  Widget _results(AppStrings s, SearchHits hits) {
    final names = _names(s);
    final passages = hits.passages;
    final shown = _showsAll
        ? passages
        : passages.take(_firstPassages).toList();
    final psalms = <Widget>[
      if (hits.psalms.isNotEmpty) ...[
        MenuHeading(s.t('tab_tehillim'), note: '${hits.psalms.length}'),
        for (final (i, p) in hits.psalms.indexed)
          _psalm(s, p, isWhole: hits.isChapter && i == 0),
      ],
    ];
    final rows = <Widget>[
      if (hits.isChapter) ...psalms,
      if (names.isNotEmpty) ...[
        MenuHeading(s.t('search_names'), note: '${names.length}'),
        ...names,
      ],
      if (passages.isNotEmpty) ...[
        MenuHeading(s.t('search_passages'), note: '${passages.length}'),
        for (final p in shown) _passage(s, p),
        if (shown.length < passages.length)
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
            onPressed: () => setState(() => _showsAll = true),
            child: Text(
              '${s.t('search_show_all')} (${passages.length})',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ),
      ],
      if (!hits.isChapter) ...psalms,
    ];
    if (rows.isEmpty) return _Nothing(strings: s);
    return ListView.builder(
      key: ValueKey(_last),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: pageInsets(context, padding: const EdgeInsets.fromLTRB(20, 0, 20, 24)),
      itemCount: rows.length,
      itemBuilder: (_, i) => rows[i],
    );
  }

  /// The prayers and blessings called by the words, in the language of the
  /// interface or in Hebrew.
  List<Widget> _names(AppStrings s) {
    final query = HebrewSearchQuery(_last);
    if (query.isTooShort) return const [];
    const hebrew = AppStrings(AppLanguage.hebrew);
    final typed = _last.trim().toLowerCase();
    bool isCalled(String key) {
      final title = HebrewSearchText(hebrew.t(key));
      return s.t(key).toLowerCase().contains(typed) ||
          query.findIn(title) != null ||
          query.findIn(title, partial: true) != null;
    }

    final all = <(String key, IconData icon, VoidCallback open)>[
      for (final service in PrayerService.values)
        (
          service.name,
          serviceIcon(service),
          () => _push(buildPrayerReader(service, s.t(service.name))),
        ),
      for (final (_, items) in berachotGroups)
        for (final (key, icon, content) in items)
          (key, icon, () => openPrayer(context, s.t(key), content)),
      (
        'tikkun_haklali',
        Icons.auto_stories_outlined,
        () => _push(
          TehillimReaderScreen(
            title: s.t('tikkun_haklali'),
            portion: ref.read(tehillimSelectionsProvider).tikkunHaklali,
            openingId: 'tikkun_haklali_opening',
            closingId: 'tikkun_haklali_closing',
          ),
        ),
      ),
      for (final id in [...tehillimPrayers, ...avotChapters])
        (
          id,
          Icons.menu_book_outlined,
          () => openPrayer(context, s.t(id), commonPrayerProvider(id)),
        ),
    ];
    return [
      for (final (key, icon, open) in all)
        if (isCalled(key)) MenuTile(title: s.t(key), icon: icon, onTap: open),
    ];
  }

  Widget _passage(AppStrings s, PassageHit hit) {
    final p = hit.passage;
    final prayer = s.t(p.prayerId);
    final source = [
      prayer,
      if (p.section.isNotEmpty && p.section != p.title && p.section != prayer)
        p.section,
    ].join(' · ');
    final note = switch (p.absence) {
      null => null,
      PassageAbsence.notToday => s.t('search_not_today'),
      PassageAbsence.withMinyan => s.t('search_with_minyan'),
      PassageAbsence.byChoice => s.t('search_by_choice'),
    };
    return _Result(
      icon: _iconOf(p.prayerId),
      title: p.title,
      source: source,
      note: note,
      text: p.text.original,
      mark: hit.mark,
      onTap: () => _open(p, hit, source, note),
    );
  }

  static IconData _iconOf(String prayerId) {
    for (final service in PrayerService.values) {
      if (service.name == prayerId) return serviceIcon(service);
    }
    for (final (_, items) in berachotGroups) {
      for (final (key, icon, _) in items) {
        if (key == prayerId) return icon;
      }
    }
    return prayerId == 'musaf'
        ? serviceIcon(PrayerService.shacharit)
        : Icons.menu_book_outlined;
  }

  void _open(SearchPassage p, PassageHit hit, String source, String? note) {
    final s = ref.read(appStringsProvider);
    final place = p.place?.at(_wordsAt(p.text.original, hit.mark));
    if (place == null) {
      _push(
        PassageScreen(
          title: ref.read(divineNamesProvider).write(p.title),
          source: source,
          note: note ?? '',
          segment: AssembledSegment(id: p.segmentId, resolvedText: p.fullText),
        ),
      );
      return;
    }
    // Musaf is read after Shacharit, in the same page.
    final serviceId = p.prayerId == 'musaf' ? 'shacharit' : p.prayerId;
    for (final service in PrayerService.values) {
      if (service.name == serviceId) {
        _push(buildPrayerReader(service, s.t(serviceId), openAt: place));
        return;
      }
    }
    FocusScope.of(context).unfocus();
    final content = [
      for (final (_, items) in berachotGroups)
        for (final (key, _, content) in items)
          if (key == p.prayerId) content,
      if (tehillimPrayers.contains(p.prayerId) ||
          avotChapters.contains(p.prayerId))
        commonPrayerProvider(p.prayerId),
    ].single;
    openPrayer(context, s.t(p.prayerId), content, openAt: place);
  }

  Widget _psalm(AppStrings s, PsalmHit hit, {required bool isWhole}) {
    final passage = TehillimPassage(hit.chapter);
    return _Result(
      icon: Icons.auto_stories_outlined,
      title: tehillimPassageLabel(passage),
      source: isWhole
          ? s.t('tab_tehillim')
          : 'פסוק ${HebrewFormatter.toHebrewNumeral(hit.verse)}',
      text: hit.text,
      mark: hit.mark,
      onTap: () => _push(
        TehillimReaderScreen(
          title: s.t('tab_tehillim'),
          portion: TehillimPortion([passage]),
          openAtWords: _wordsAt(hit.text, hit.mark),
        ),
      ),
    );
  }

  /// The found words and what follows them, to know the place by.
  static String _wordsAt(String text, ({int start, int end})? mark) {
    if (mark == null) return '';
    final end = mark.end + 20;
    return text.substring(mark.start, end < text.length ? end : text.length);
  }
}

class _Suggestions extends StatelessWidget {
  const _Suggestions({required this.title, required this.onChosen});

  final String title;
  final ValueChanged<String> onChosen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ListView(
      padding: pageInsets(context, padding: const EdgeInsets.symmetric(horizontal: 20)),
      children: [
        MenuHeading(title),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final words in searchSuggestions)
              ActionChip(
                label: Text(words),
                labelStyle: TextStyle(fontSize: 17, color: colors.primary),
                backgroundColor: colors.surface,
                side: BorderSide(color: colors.border),
                shape: const StadiumBorder(),
                onPressed: () => onChosen(words),
              ),
          ],
        ),
      ],
    );
  }
}

class _Nothing extends StatelessWidget {
  const _Nothing({required this.strings});

  final AppStrings strings;

  @override
  Widget build(BuildContext context) => ListView(
    padding: pageInsets(context, padding: const EdgeInsets.symmetric(horizontal: 20)),
    children: [
      MenuHeading(strings.t('search_none')),
      Text(
        strings.t('search_none_sub'),
        style: TextStyle(fontSize: 17, color: context.colors.textSecondary),
      ),
    ],
  );
}

/// A found passage, with the words marked.
class _Result extends ConsumerWidget {
  const _Result({
    required this.icon,
    required this.title,
    required this.source,
    required this.text,
    required this.mark,
    required this.onTap,
    this.note,
  });

  final IconData icon;
  final String title;
  final String source;
  final String? note;
  final String text;
  final ({int start, int end})? mark;
  final VoidCallback onTap;

  /// The words before the mark that are shown for context.
  static const _wordsBefore = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final names = ref.watch(divineNamesProvider);
    final m = mark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
            child: Row(
              children: [
                Icon(icon, size: 26, color: colors.primary),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        names.write(title),
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: colors.textPrimary,
                        ),
                      ),
                      Text.rich(
                        TextSpan(
                          text: source,
                          children: [
                            if (note != null)
                              TextSpan(
                                text: ' · $note',
                                style: TextStyle(
                                  color: colors.seasonal,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                          ],
                        ),
                        style: TextStyle(
                          fontSize: 16,
                          color: colors.textSecondary,
                        ),
                      ),
                      _snippet(
                        colors,
                        ref.watch(prayerFontInUseProvider)
                            .forText(text),
                        names.write(text),
                        m == null
                            ? null
                            : (
                                start: names.offsetIn(text, m.start),
                                end: names.offsetIn(text, m.end),
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget _snippet(
    AppColors colors,
    PrayerFont font,
    String text,
    ({int start, int end})? m,
  ) {
    var from = 0;
    if (m != null) {
      from = m.start;
      for (var i = 0; i < _wordsBefore && from > 0; i++) {
        from = text.lastIndexOf(' ', from - 2) + 1;
      }
    }
    return Text.rich(
      TextSpan(
        children: [
          if (from > 0) const TextSpan(text: '…'),
          if (m == null)
            TextSpan(text: font.write(text))
          else ...[
            TextSpan(text: font.write(text.substring(from, m.start))),
            TextSpan(
              text: font.write(text.substring(m.start, m.end)),
              style: TextStyle(
                backgroundColor: colors.seasonal.withValues(alpha: 0.22),
              ),
            ),
            TextSpan(text: font.write(text.substring(m.end))),
          ],
        ],
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textDirection: TextDirection.rtl,
      style: TextStyle(
        fontFamily: font.family,
        fontSize: 18,
        height: 1.5,
        color: colors.prayerText,
      ),
    );
  }
}
