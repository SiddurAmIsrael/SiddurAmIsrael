import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/layout/page_width.dart';
import 'package:siddur_am_israel_chai/presentation/pages/berachot/berachot_screen.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/search_button.dart';
import 'package:siddur_am_israel_chai/presentation/providers/avot_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/menu_tile.dart';

/// The six chapters of Pirkei Avot; in season, that of the week comes first.
class PirkeiAvotScreen extends ConsumerWidget {
  const PirkeiAvotScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final ofWeek = ref.watch(avotOfWeekProvider);

    Widget tile(String id, IconData icon) => MenuTile(
          title: s.t(id),
          subtitle: avotOpenings[id],
          icon: icon,
          onTap: () => openPrayer(context, s.t(id), commonPrayerProvider(id)),
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('pirkei_avot')),
        actions: const [SearchButton()],
      ),
      body: ListView(
        padding: pageInsets(
          context,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          width: widePage,
        ),
        children: [
          if (ofWeek.isNotEmpty) ...[
            MenuHeading(s.t('avot_this_week')),
            TileColumns(
              children: [for (final id in ofWeek) tile(id, Icons.bookmark)],
            ),
          ],
          MenuHeading(s.t('avot_all')),
          TileColumns(
            children: [
              for (final id in avotChapters) tile(id, Icons.menu_book_outlined),
            ],
          ),
        ],
      ),
    );
  }
}
