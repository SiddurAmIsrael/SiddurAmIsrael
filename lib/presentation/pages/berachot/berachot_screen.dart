import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/domain/entities/assembled_segment.dart';
import 'package:siddur_am_israel_chai/domain/entities/prayer_search.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/layout/page_width.dart';
import 'package:siddur_am_israel_chai/presentation/pages/avot/pirkei_avot_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/prayers/prayer_screen.dart';
import 'package:siddur_am_israel_chai/presentation/providers/berachot_catalog.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/menu_tile.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/search_button.dart';

/// The "ברכות" tab.
class BerachotScreen extends ConsumerWidget {
  const BerachotScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('tab_berachot')),
        actions: const [SearchButton()],
      ),
      body: ListView(
        padding: pageInsets(context, padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), width: widePage),
        children: [
          for (final (heading, items) in berachotGroups) ...[
            MenuHeading(s.t(heading), note: s.t('${heading}_note')),
            TileColumns(
              children: [
                for (final (key, icon, content) in items)
                  MenuTile(
                    title: s.t(key),
                    subtitle: s.t('${key}_sub'),
                    icon: icon,
                    onTap: () => openPrayer(context, s.t(key), content),
                  ),
                if (heading == 'group_shabbat')
                  MenuTile(
                    title: s.t('pirkei_avot'),
                    subtitle: s.t('pirkei_avot_sub'),
                    icon: Icons.menu_book_outlined,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PirkeiAvotScreen(),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Opens [content] in the reading screen, right-to-left in every language.
void openPrayer(
  BuildContext context,
  String title,
  FutureProvider<List<AssembledSegment>> content, {
  PrayerPlace? openAt,
}) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Directionality(
          textDirection: TextDirection.rtl,
          child: PrayerScreen(
            title: title,
            contentProvider: content,
            openAt: openAt,
          ),
        ),
      ),
    );
