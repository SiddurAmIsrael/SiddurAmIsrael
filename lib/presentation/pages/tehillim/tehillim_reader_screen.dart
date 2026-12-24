import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:siddur_am_israel_chai/core/utils/hebrew_formatter.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/tehillim_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/font_size_control.dart';

/// Psalm 119 has eight verses for each letter of the alphabet.
const _alphabeticPsalm = 119;
const _versesPerLetter = 8;

String _letterOf(int verse) =>
    'אבגדהוזחטיכלמנסעפצקרשת'[(verse - 1) ~/ _versesPerLetter];

/// "פרקים א׳–ט׳", "פרק כ״ג" or, within Psalm 119, "פרק קי״ט, א–ל".
String tehillimPortionLabel(TehillimPortion portion) {
  String n(int chapter) => HebrewFormatter.toHebrewNumeral(chapter);
  final first = portion.first;
  final last = portion.last;
  if (first.chapter != last.chapter) {
    return 'פרקים ${n(first.chapter)}–${n(last.chapter)}';
  }
  final isWhole = first.fromVerse == 1 && first.toVerse == null;
  if (isWhole || first.chapter != _alphabeticPsalm) {
    return 'פרק ${n(first.chapter)}';
  }
  final to = first.toVerse;
  return 'פרק ${n(first.chapter)}, '
      '${_letterOf(first.fromVerse)}–${to == null ? 'ת' : _letterOf(to)}';
}

/// Reads one [TehillimPortion]. A single chapter can be paged to its
/// neighbours; a daily portion scrolls as a whole.
class TehillimReaderScreen extends ConsumerStatefulWidget {
  const TehillimReaderScreen({
    super.key,
    required this.title,
    required this.portion,
  });

  final String title;
  final TehillimPortion portion;

  @override
  ConsumerState<TehillimReaderScreen> createState() =>
      _TehillimReaderScreenState();
}

class _TehillimReaderScreenState extends ConsumerState<TehillimReaderScreen> {
  late TehillimPortion _portion = widget.portion;

  bool get _isSingleChapter =>
      _portion == TehillimPortion([TehillimPassage(_portion.first.chapter)]);

  void _go(int chapter) => setState(
      () => _portion = TehillimPortion([TehillimPassage(chapter)]));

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
              data: (b) => ListView.builder(
                // A new chapter opens at its top.
                key: ValueKey(_portion),
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                itemCount: _portion.passages.length,
                itemBuilder: (_, i) =>
                    _Passage(passage: _portion.passages[i], book: b),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.border)),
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
                const FontSizeControl(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Passage extends ConsumerWidget {
  const _Passage({required this.passage, required this.book});

  final TehillimPassage passage;
  final TehillimBook book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final factor = ref.watch(fontSizeFactorProvider);
    final verses = book.versesOf(passage);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(
          'פרק ${HebrewFormatter.toHebrewNumeral(passage.chapter)}',
          size: 20 * factor,
        ),
        if (passage.chapter == _alphabeticPsalm)
          for (var i = 0; i < verses.length; i += _versesPerLetter) ...[
            _Heading(_letterOf(verses[i].$1), size: 18 * factor),
            _verses(verses.skip(i).take(_versesPerLetter).toList(), factor),
          ]
        else
          _verses(verses, factor),
      ],
    );
  }

  Widget _verses(List<(int, String)> verses, double factor) {
    return Text.rich(
      TextSpan(children: [
        for (final (i, (number, text)) in verses.indexed) ...[
          TextSpan(
            text: '${HebrewFormatter.toHebrewNumeral(number)} ',
            style: TextStyle(
              fontSize: 14 * factor,
              color: AppColors.textSecondary,
            ),
          ),
          TextSpan(text: i == verses.length - 1 ? text : '$text\n'),
        ],
      ]),
      textDirection: TextDirection.rtl,
      style: GoogleFonts.notoSerifHebrew(
        fontSize: 22 * factor,
        height: 1.6,
        color: AppColors.primaryDark,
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
            color: AppColors.primary,
          ),
        ),
      );
}
