import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:siddur_am_israel_chai/domain/entities/avot_season.dart';
import 'package:siddur_am_israel_chai/domain/entities/city.dart';
import 'package:siddur_am_israel_chai/domain/entities/havdalah_time.dart';
import 'package:siddur_am_israel_chai/domain/entities/page_design.dart';
import 'package:siddur_am_israel_chai/domain/entities/user_context.dart';
import 'package:siddur_am_israel_chai/presentation/constants/app_config.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_locale.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/pages/settings/color_theme_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/settings/prayer_font_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/settings/settings_pickers.dart';
import 'package:siddur_am_israel_chai/presentation/pages/settings/sick_prayer_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/settings/yahrzeits_screen.dart';
import 'package:siddur_am_israel_chai/presentation/providers/avot_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/calendar_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/device_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_dimens.dart';
import 'package:siddur_am_israel_chai/presentation/theme/color_theme.dart';
import 'package:siddur_am_israel_chai/presentation/theme/prayer_font.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/settings_card.dart';
import 'package:url_launcher/url_launcher.dart';

String _purimKey(PurimDate date) => switch (date) {
  PurimDate.fourteenth => 'purim_14',
  PurimDate.fifteenth => 'purim_15',
  PurimDate.both => 'purim_both',
};

String _candlesLabel(AppStrings s, int? minutes) => minutes == null
    ? s.t('candles_by_place')
    : s.t('candles_minutes').replaceFirst('{count}', '$minutes');

String _havdalahLabel(AppStrings s, HavdalahTime time) => switch (time) {
  HavdalahTime.degrees8Point5 => s.t('havdalah_stars'),
  HavdalahTime.minutes72 => s.t('havdalah_rabbeinu_tam'),
  _ =>
    s
        .t('havdalah_minutes')
        .replaceFirst('{count}', '${time.minutesAfterSunset}'),
};

/// Opens the mail app; without one, copies the address. The subject names the
/// version and the nusach, which are needed to find the text in question.
Future<void> _writeToUs(
  BuildContext context,
  WidgetRef ref,
  AppStrings s,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final nusach = ref.read(nusachProvider);
  final version = await ref.read(appInfoProvider).version();
  final subject = s
      .t('contact_subject')
      .replaceFirst('{version}', version ?? '?')
      .replaceFirst('{nusach}', s.t('nusach_$nusach'));
  var opened = false;
  try {
    opened = await launchUrl(AppConfig.contactUri(subject));
  } on Exception {
    // No mail app is set up.
  }
  ref.read(ratingRequestsProvider).contacted();
  if (opened) return;
  await Clipboard.setData(const ClipboardData(text: AppConfig.contactEmail));
  messenger.showSnackBar(SnackBar(content: Text(s.t('contact_copied'))));
}

/// Whose prayer it is, and how it is said.
class PrayerSettingsPage extends ConsumerWidget {
  const PrayerSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final nusach = ref.watch(nusachProvider);
    final avotSeason = ref.watch(avotSeasonInForceProvider);

    return SettingsPage(
      title: s.t('section_my_prayer'),
      children: [
        SettingsCard(
          children: [
            SettingsRow(
              icon: Icons.menu_book_outlined,
              title: s.t('section_nusach'),
              value: s.t('nusach_$nusach'),
              onTap: () => pickOne(
                context,
                ref,
                options: nusachChoices,
                current: nusach,
                label: (n) => s.t('nusach_$n'),
                onChosen: ref.read(nusachProvider.notifier).set,
              ),
            ),
            SettingsSwitch(
              icon: Icons.groups_outlined,
              title: s.t('with_minyan'),
              value: ref.watch(withMinyanProvider),
              onChanged: ref.read(withMinyanProvider.notifier).set,
            ),
            SettingsSwitch(
              icon: Icons.person_outline,
              title: s.t('i_am_woman'),
              value: ref.watch(userGenderProvider) == Gender.female,
              onChanged: (isWoman) => ref
                  .read(userGenderProvider.notifier)
                  .set(isWoman ? Gender.female : Gender.male),
            ),
          ],
        ),
        SettingsCard(
          children: [
            SettingsRow(
              icon: Icons.history_edu_outlined,
              title: s.t('avot_season'),
              value: s.t('avot_${avotSeason.name}'),
              onTap: () => pickOne(
                context,
                ref,
                options: AvotSeason.values,
                current: avotSeason,
                label: (a) => s.t('avot_${a.name}'),
                onChosen: ref.read(avotSeasonProvider.notifier).set,
              ),
            ),
            SettingsRow(
              icon: Icons.healing_outlined,
              title: s.t('sick_prayer'),
              note: s.t('sick_prayer_sub'),
              onTap: () => openSettingsPage(context, const SickPrayerScreen()),
            ),
            SettingsRow(
              icon: Icons.event_repeat_outlined,
              title: s.t('yahrzeits'),
              note: s.t('yahrzeits_sub'),
              onTap: () => openSettingsPage(context, const YahrzeitsScreen()),
            ),
          ],
        ),
      ],
    );
  }
}

/// How the text looks, and what happens while reading.
class TextSettingsPage extends ConsumerWidget {
  const TextSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final font = ref.watch(prayerFontInUseProvider);

    return SettingsPage(
      title: s.t('section_text_reading'),
      children: [
        SettingsCard(
          children: [
            TextSizeSetting(sampleFont: font),
            SettingsRow(
              icon: Icons.auto_stories_outlined,
              title: s.t('page_design'),
              value: s.t('design_${ref.watch(pageDesignProvider).name}'),
              onTap: () => pickOne(
                context,
                ref,
                options: PageDesign.values,
                current: ref.read(pageDesignProvider),
                label: (d) => s.t('design_${d.name}'),
                onChosen: ref.read(pageDesignProvider.notifier).set,
              ),
            ),
            SettingsRow(
              icon: Icons.text_fields,
              title: s.t('prayer_font'),
              value: s.t('font_${font.name}'),
              onTap: () => openSettingsPage(context, const PrayerFontScreen()),
            ),
            SettingsSwitch(
              icon: Icons.title,
              title: s.t('show_labels'),
              value: ref.watch(showSegmentLabelsProvider),
              onChanged: ref.read(showSegmentLabelsProvider.notifier).set,
            ),
            SettingsSwitch(
              icon: Icons.visibility_outlined,
              title: s.t('show_divine_names'),
              note: s.t('show_divine_names_sub'),
              value: ref.watch(showDivineNamesProvider),
              onChanged: ref.read(showDivineNamesProvider.notifier).set,
            ),
          ],
        ),
        SettingsCard(
          title: s.t('section_reading'),
          children: [
            SettingsSwitch(
              icon: Icons.light_mode_outlined,
              title: s.t('keep_screen_on'),
              value: ref.watch(keepScreenOnProvider),
              onChanged: ref.read(keepScreenOnProvider.notifier).set,
            ),
            SettingsSwitch(
              icon: Icons.swipe_down_alt_outlined,
              title: s.t('auto_scroll'),
              note: s.t('auto_scroll_sub'),
              value: ref.watch(autoScrollEnabledProvider),
              onChanged: ref.read(autoScrollEnabledProvider.notifier).set,
            ),
          ],
        ),
      ],
    );
  }
}

/// The place, and the times that depend on it.
class PlaceSettingsPage extends ConsumerWidget {
  const PlaceSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final purimDate = ref.watch(purimDateProvider);
    final candleMinutes = ref.watch(candleLightingMinutesProvider);
    final havdalahTime = ref.watch(havdalahTimeProvider);
    final city = ref.watch(selectedCityProvider);
    final isGps = ref.watch(locationModeProvider) == 'gps';

    return SettingsPage(
      title: s.t('section_place_times'),
      children: [
        SettingsCard(
          children: [
            SettingsSwitch(
              icon: Icons.my_location,
              title: s.t('use_gps'),
              note: s.t('use_gps_sub'),
              value: isGps,
              onChanged: (v) {
                ref.read(locationModeProvider.notifier).set(v ? 'gps' : 'city');
                if (v) ref.invalidate(currentLocationProvider);
              },
            ),
            if (!isGps)
              SettingsRow(
                icon: Icons.location_city_outlined,
                title: s.t('city_for_times'),
                value: city.name,
                onTap: () => pickCity(context, ref, city.id),
              ),
            SettingsRow(
              icon: Icons.celebration_outlined,
              title: s.t('section_purim'),
              value: s.t(_purimKey(purimDate)),
              onTap: () => pickOne(
                context,
                ref,
                options: PurimDate.values,
                current: purimDate,
                label: (d) => s.t(_purimKey(d)),
                onChosen: ref.read(purimDateProvider.notifier).set,
              ),
            ),
          ],
        ),
        SettingsCard(
          title: s.t('section_shabbat_times'),
          children: [
            SettingsRow(
              icon: Icons.local_fire_department_outlined,
              title: s.t('candle_lighting'),
              value: _candlesLabel(s, candleMinutes),
              onTap: () => pickOne<int?>(
                context,
                ref,
                options: const [null, ...City.candleLightingChoices],
                current: candleMinutes,
                label: (m) => _candlesLabel(s, m),
                onChosen: ref.read(candleLightingMinutesProvider.notifier).set,
              ),
            ),
            SettingsRow(
              icon: Icons.auto_awesome_outlined,
              title: s.t('havdalah_time'),
              value: _havdalahLabel(s, havdalahTime),
              note:
                  !ref.watch(isInIsraelProvider) &&
                      havdalahTime.minutesAfterSunset != null
                  ? s.t('havdalah_abroad')
                  : null,
              onTap: () => pickOne(
                context,
                ref,
                options: HavdalahTime.values,
                current: havdalahTime,
                label: (h) => _havdalahLabel(s, h),
                onChosen: ref.read(havdalahTimeProvider.notifier).set,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Colours and language.
class LookSettingsPage extends ConsumerWidget {
  const LookSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final themeMode = ref.watch(themeModeProvider);
    final colors = ColorTheme.byName(ref.watch(colorThemeProvider));
    final lang = ref.watch(appLanguageEnumProvider);

    return SettingsPage(
      title: s.t('section_look'),
      children: [
        SettingsCard(
          children: [
            SettingsRow(
              icon: Icons.dark_mode_outlined,
              title: s.t('section_background'),
              value: s.t('theme_$themeMode'),
              onTap: () => pickOne(
                context,
                ref,
                options: [
                  for (final mode in const [
                    ThemeMode.light,
                    ThemeMode.dark,
                    ThemeMode.system,
                  ])
                    mode.name,
                ],
                current: themeMode,
                label: (m) => s.t('theme_$m'),
                onChosen: ref.read(themeModeProvider.notifier).set,
              ),
            ),
            SettingsRow(
              icon: Icons.palette_outlined,
              title: s.t('color_theme'),
              value: s.t('colors_${colors.name}'),
              onTap: () => openSettingsPage(context, const ColorThemeScreen()),
            ),
            SettingsRow(
              icon: Icons.language,
              title: s.t('section_language'),
              value: lang.nativeName,
              onTap: () => pickOne(
                context,
                ref,
                options: AppLanguage.values,
                current: lang,
                label: (l) => l.nativeName,
                onChosen: (l) =>
                    ref.read(appLanguageProvider.notifier).set(l.code),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// How to reach us, and where the texts are from.
class AboutSettingsPage extends ConsumerWidget {
  const AboutSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);

    return SettingsPage(
      title: s.t('section_about'),
      children: [
        SettingsCard(
          children: [
            SettingsRow(
              icon: Icons.mail_outline,
              title: s.t('contact_send'),
              note: AppConfig.contactEmail,
              onTap: () => _writeToUs(context, ref, s),
            ),
            if (ref.watch(storeRatingProvider).isOffered)
              SettingsRow(
                icon: Icons.star_outline,
                title: s.t('rate_app'),
                note: s.t('rate_app_note'),
                onTap: ref.read(ratingInvitationProvider.notifier).accept,
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Text(
            s.t('text_credits'),
            style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// The size of the prayer text, with a sample of it.
class TextSizeSetting extends ConsumerWidget {
  const TextSizeSetting({super.key, required this.sampleFont});

  final PrayerFont sampleFont;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final factor = ref.watch(fontSizeFactorProvider);
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.background,
              border: Border.all(color: colors.border),
              borderRadius: BorderRadius.circular(10),
            ),
            child: PrayerFontSample(sampleFont, size: 22 * factor),
          ),
          Row(
            children: [
              const Text('א', style: TextStyle(fontSize: 14)),
              Expanded(
                child: Slider(
                  value: factor,
                  min: AppDimens.fontFactorMin,
                  max: AppDimens.fontFactorMax,
                  divisions: AppDimens.fontFactorDivisions,
                  label: '${(factor * 100).round()}%',
                  activeColor: colors.primary,
                  semanticFormatterCallback: (v) =>
                      '${ref.read(appStringsProvider).t('section_font')} '
                      '${(v * 100).round()}%',
                  onChanged: ref.read(fontSizeFactorProvider.notifier).set,
                ),
              ),
              const Text('א', style: TextStyle(fontSize: 22)),
            ],
          ),
        ],
      ),
    );
  }
}
