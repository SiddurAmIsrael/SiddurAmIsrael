import 'package:siddur_am_israel_chai/core/utils/hebrew_formatter.dart';
import 'package:siddur_am_israel_chai/core/utils/hebrew_search.dart';
import 'package:siddur_am_israel_chai/domain/entities/prayer_search.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim.dart';

/// Finds words in the prayers and in Tehillim.
class PrayerSearch {
  PrayerSearch({required this.passages, required TehillimBook book})
      : _psalms = [
          for (final (c, verses) in book.chapters.indexed)
            for (final (v, text) in verses.indexed)
              (chapter: c + 1, verse: v + 1, text: HebrewSearchText(text)),
        ];

  final List<SearchPassage> passages;
  final List<({int chapter, int verse, HebrewSearchText text})> _psalms;

  SearchHits find(String typed) {
    final query = HebrewSearchQuery(typed);
    final chapter = _chapterOf(typed);
    if (query.isTooShort && chapter == null) return const SearchHits();
    final hits = _find(query, chapter, partial: false);
    if (hits.passages.isNotEmpty ||
        hits.psalms.isNotEmpty ||
        !query.hasPartial) {
      return hits;
    }
    return _find(query, chapter, partial: true);
  }

  SearchHits _find(
    HebrewSearchQuery query,
    int? chapter, {
    required bool partial,
  }) =>
      SearchHits(
        passages: query.isTooShort ? const [] : _passages(query, partial),
        psalms: [
          if (chapter != null)
            for (final p in _psalms)
              if (p.chapter == chapter && p.verse == 1)
                PsalmHit(chapter, 1, p.text.original, null),
          if (!query.isTooShort)
            for (final p in _psalms)
              if (query.findIn(p.text, partial: partial) case final mark?)
                PsalmHit(p.chapter, p.verse, p.text.original, mark),
        ],
        isChapter: chapter != null,
      );

  /// What is called by the words comes first, then what is said today.
  List<PassageHit> _passages(HebrewSearchQuery query, bool partial) {
    final byPlace = <String, PassageHit>{};
    final exact = <String>{};
    final named = <String>{};
    final titled = <String>{};
    final asked = query.text.words.join(' ');
    for (final p in passages) {
      final key = '${p.prayerId}/${p.segmentId}';
      final mark = query.findIn(p.text, partial: partial);
      final isNamed = query.findIn(p.titleText, partial: partial) != null;
      if (mark == null) {
        // The title stands for all the passages under it.
        if (!isNamed || !titled.add('${p.prayerId}/${p.title}')) continue;
      }
      if (isNamed) {
        named.add(key);
        if (p.titleText.words.join(' ') == asked) exact.add(key);
        titled.add('${p.prayerId}/${p.title}');
      }
      final known = byPlace[key];
      final isBetter = known == null ||
          (known.passage.absence != null && p.absence == null) ||
          (known.mark == null && mark != null && p.absence == null);
      if (isBetter) byPlace[key] = PassageHit(p, mark);
    }
    int rank(MapEntry<String, PassageHit> e) =>
        (exact.contains(e.key)
            ? 0
            : named.contains(e.key)
            ? 1
            : 2) +
        (e.value.passage.absence == null ? 0 : 3);
    final entries = byPlace.entries.toList();
    return [
      for (var r = 0; r <= 5; r++)
        for (final e in entries)
          if (rank(e) == r) e.value,
    ];
  }

  static const _chapterWords = {'תהילימ', 'תהלימ', 'פרק', 'מזמור'};

  /// The psalm asked for by its number: "כ״ג", "23" or "תהילים כג".
  static int? _chapterOf(String typed) {
    final words = [
      for (final w in _withoutQuotes(typed).words)
        if (!_chapterWords.contains(w)) w,
    ];
    if (words.length != 1) return null;
    final number = int.tryParse(words.single) ?? _numerals[words.single];
    return number != null && number >= 1 && number <= TehillimBook.chapterCount
        ? number
        : null;
  }

  static HebrewSearchText _withoutQuotes(String text) =>
      HebrewSearchText(text.replaceAll(RegExp('[׳״\'"’”]'), ''));

  static final _numerals = {
    for (var n = 1; n <= TehillimBook.chapterCount; n++)
      _withoutQuotes(HebrewFormatter.toHebrewNumeral(n)).words.single: n,
  };
}
