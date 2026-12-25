import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/pages/search/search_screen.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';

/// Opens the search.
class SearchButton extends ConsumerWidget {
  const SearchButton({super.key}) : _isFilled = false;

  /// On a round surface, beside the compass.
  const SearchButton.filled({super.key}) : _isFilled = true;

  final bool _isFilled;

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
    style: _isFilled
        ? IconButton.styleFrom(
            backgroundColor: context.colors.surface,
            foregroundColor: context.colors.primary,
            minimumSize: const Size(48, 48),
          )
        : null,
    icon: const Icon(Icons.search),
    tooltip: ref.watch(appStringsProvider).t('search'),
    onPressed: () => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SearchScreen()),
    ),
  );
}
