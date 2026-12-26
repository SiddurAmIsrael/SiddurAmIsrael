import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/domain/entities/assembled_segment.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';

/// A blessing of the "ברכות" tab. [key] names its title in the interface
/// strings, `<key>_sub` its description.
typedef BerachaItem = (
  String key,
  IconData icon,
  FutureProvider<List<AssembledSegment>> content,
);

/// From the blessings said every day to those said when the occasion comes.
/// `<group>_note` says how often the group is used.
final List<(String heading, List<BerachaItem> items)> berachotGroups = [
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
      (
        'brit_milah',
        Icons.child_friendly_outlined,
        nusachPrayerProvider('brit_milah'),
      ),
    ],
  ),
  (
    'group_year',
    [
      (
        'chanukah_candles',
        Icons.local_fire_department_outlined,
        nusachPrayerProvider('chanukah_candles'),
      ),
      (
        'birkat_ilanot',
        Icons.local_florist_outlined,
        nusachPrayerProvider('birkat_ilanot'),
      ),
      (
        'chametz',
        Icons.search_outlined,
        nusachPrayerProvider('chametz'),
      ),
      (
        'eicha',
        Icons.menu_book_outlined,
        commonPrayerProvider('eicha'),
      ),
      (
        'kinot_night',
        Icons.nights_stay_outlined,
        nusachPrayerProvider('kinot_night'),
      ),
      (
        'kinot_day',
        Icons.wb_twilight_outlined,
        nusachPrayerProvider('kinot_day'),
      ),
    ],
  ),
];
