import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/domain/entities/assembled_segment.dart';
import 'package:siddur_am_israel_chai/domain/entities/prayer_search.dart';
import 'package:siddur_am_israel_chai/domain/entities/user_context.dart';
import 'package:siddur_am_israel_chai/domain/services/prayer_search.dart';
import 'package:siddur_am_israel_chai/domain/services/prayer_search_indexer.dart';
import 'package:siddur_am_israel_chai/presentation/constants/search_titles.dart';
import 'package:siddur_am_israel_chai/presentation/providers/avot_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/berachot_catalog.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/tehillim_providers.dart';

/// Prayers around the reading of Tehillim, by their template.
const tehillimPrayers = ['tehillim_before', 'tehillim_after'];

/// Blessings whose text is one for every nusach.
const _common = {
  'borei_nefashot',
  'eicha',
  'eruv_tavshilin',
  'sukkah_blessing',
  ...tehillimPrayers,
  ...avotChapters,
};

typedef _Content = FutureProvider<List<AssembledSegment>>;

/// Everything the search looks in, in the user's nusach and as it is today.
/// Built when the search is opened.
final prayerSearchProvider = FutureProvider<PrayerSearch>((
  ref,
) async {
  final day = ref.watch(userContextProvider);
  final shacharit = ref.watch(shacharitContextProvider);
  final mincha = ref.watch(minchaContextProvider);
  final maariv = ref.watch(maarivContextProvider);

  final wanted = <(String id, UserContext, _Content)>[
    ('shacharit', shacharit, shacharitProvider),
    ('mincha', mincha, minchaProvider),
    ('maariv', maariv, maarivProvider),
    for (final (_, items) in berachotGroups)
      for (final (key, _, content) in items)
        (key, key == 'tikkun_chatzot' ? maariv : day, content),
    for (final id in [...tehillimPrayers, ...avotChapters])
      (id, day, commonPrayerProvider(id)),
  ];
  final indexer = PrayerSearchIndexer(
    ref.watch(prayerRepositoryProvider),
    const SearchTitles(),
  );
  // Listen to all of them before the first wait, so that none is dropped.
  final book = ref.watch(tehillimBookProvider.future);
  final contents = [for (final (_, _, c) in wanted) ref.watch(c.future)];

  final passages = <SearchPassage>[];
  for (final (i, (id, context, _)) in wanted.indexed) {
    final isShared = _common.contains(id) || id == 'mincha';
    passages.addAll(
      await indexer.index(
        SearchSource(
          id: id,
          templateId: isShared ? id : '${id}_${context.nusach}',
          context: context,
          today: await contents[i],
        ),
      ),
    );
  }
  return PrayerSearch(passages: passages, book: await book);
});
