import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/domain/entities/assembled_segment.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/pages/prayers/prayer_screen.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/menu_tile.dart';

typedef _Item = (
  String key,
  IconData icon,
  FutureProvider<List<AssembledSegment>> content,
);

/// The "ברכות" tab, from the blessings said every day to those said when the
/// occasion comes. A string key names the title; `<key>_sub` is its
/// description, and `<group>_note` says how often the group is used.
class BerachotScreen extends ConsumerWidget {
  const BerachotScreen({super.key});

  static final List<(String heading, List<_Item> items)> _groups = [
    (
      'group_after_eating',
      [
        ('birkat_hamazon', Icons.bakery_dining_outlined, birkatHamazonProvider),
        ('meein_shalosh', Icons.local_cafe_outlined, meeinShaloshProvider),
        (
          'borei_nefashot',
          Icons.local_drink_outlined,
          commonPrayerProvider('borei_nefashot'),
        ),
      ],
    ),
    (
      'group_night',
      [
        (
          'shema_al_hamita',
          Icons.bedtime_outlined,
          nusachPrayerProvider('shema_al_hamita'),
        ),
        ('tikkun_chatzot', Icons.dark_mode_outlined, tikkunChatzotProvider),
        (
          'kiddush_levana',
          Icons.nightlight_outlined,
          nusachPrayerProvider('kiddush_levana'),
        ),
      ],
    ),
    (
      'group_shabbat',
      [
        (
          'hafrashat_challah',
          Icons.cookie_outlined,
          nusachPrayerProvider('hafrashat_challah'),
        ),
        (
          'candle_lighting',
          Icons.local_fire_department_outlined,
          nusachPrayerProvider('candle_lighting'),
        ),
        ('kiddush', Icons.wine_bar_outlined, nusachPrayerProvider('kiddush')),
        (
          'kiddush_day',
          Icons.wb_sunny_outlined,
          nusachPrayerProvider('kiddush_day'),
        ),
        (
          'havdalah',
          Icons.auto_awesome_outlined,
          nusachPrayerProvider('havdalah'),
        ),
      ],
    ),
    (
      'group_yom_tov',
      [
        (
          'eruv_tavshilin',
          Icons.egg_outlined,
          commonPrayerProvider('eruv_tavshilin'),
        ),
        (
          'yom_tov_kiddush',
          Icons.wine_bar_outlined,
          nusachPrayerProvider('yom_tov_kiddush'),
        ),
        (
          'yom_tov_kiddush_day',
          Icons.wb_sunny_outlined,
          nusachPrayerProvider('yom_tov_kiddush_day'),
        ),
        (
          'sukkah_blessing',
          Icons.cottage_outlined,
          commonPrayerProvider('sukkah_blessing'),
        ),
      ],
    ),
    (
      'group_occasions',
      [
        (
          'tefilat_haderech',
          Icons.directions_walk_outlined,
          tefilatHaderechProvider,
        ),
        (
          'lightning',
          Icons.thunderstorm_outlined,
          nusachPrayerProvider('lightning'),
        ),
        (
          'hagomel',
          Icons.volunteer_activism_outlined,
          nusachPrayerProvider('hagomel'),
        ),
        (
          'sheva_brachot',
          Icons.favorite_outline,
          nusachPrayerProvider('sheva_brachot'),
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.t('tab_berachot'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          for (final (heading, items) in _groups) ...[
            MenuHeading(s.t(heading), note: s.t('${heading}_note')),
            for (final (key, icon, content) in items)
              MenuTile(
                title: s.t(key),
                subtitle: s.t('${key}_sub'),
                icon: icon,
                onTap: () => openPrayer(context, s.t(key), content),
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
  FutureProvider<List<AssembledSegment>> content,
) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Directionality(
          textDirection: TextDirection.rtl,
          child: PrayerScreen(title: title, contentProvider: content),
        ),
      ),
    );
