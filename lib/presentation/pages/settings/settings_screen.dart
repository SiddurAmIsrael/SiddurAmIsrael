// The nusach/purim selectors keep RadioListTile bound directly to the
// persistent providers. Flutter's RadioListTile group API (groupValue/
// onChanged) is deprecated in favor of a RadioGroup ancestor, but introducing
// that ancestor would restructure the provider-bound tiles for no behavioral
// gain, so the deprecation is suppressed locally here instead.
// ignore_for_file: deprecated_member_use
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:siddur_am_israel_chai/core/data/cities.dart';
import 'package:siddur_am_israel_chai/domain/entities/avot_season.dart';
import 'package:siddur_am_israel_chai/domain/entities/page_design.dart';
import 'package:siddur_am_israel_chai/domain/entities/city.dart';
import 'package:siddur_am_israel_chai/domain/entities/havdalah_time.dart';
import 'package:siddur_am_israel_chai/domain/entities/user_context.dart';
import 'package:siddur_am_israel_chai/presentation/constants/app_config.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_locale.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/layout/page_width.dart';
import 'package:siddur_am_israel_chai/presentation/pages/settings/reminders_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/settings/sick_prayer_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/settings/yahrzeits_screen.dart';
import 'package:siddur_am_israel_chai/presentation/providers/avot_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/calendar_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/device_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/pages/settings/color_theme_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/settings/prayer_font_screen.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/theme/color_theme.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_dimens.dart';

/// Bottom sheet to choose the city used for the calendar's zmanim.
Future<void> _pickCity(
    BuildContext context, WidgetRef ref, String currentId) async {
  final s = ref.read(appStringsProvider);
  final id = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    backgroundColor: context.colors.background,
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(s.t('choose_city'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: context.colors.primary)),
            ),
            for (final c in kCities)
              ListTile(
                title: Text(c.name),
                trailing: c.id == currentId
                    ? Icon(Icons.check, color: context.colors.primary)
                    : null,
                onTap: () => Navigator.pop(ctx, c.id),
              ),
          ],
        ),
      ),
    ),
  );
  if (id != null) ref.read(selectedCityIdProvider.notifier).set(id);
}

String _purimKey(PurimDate date) => switch (date) {
      PurimDate.fourteenth => 'purim_14',
      PurimDate.fifteenth => 'purim_15',
      PurimDate.both => 'purim_both',
    };

/// Bottom sheet to choose one of [options].
Future<void> _pickOne<T>(
  BuildContext context,
  WidgetRef ref, {
  required List<T> options,
  required T current,
  required String Function(T) label,
  required void Function(T) onChosen,
}) async {
  // Wrapped, so that a null option differs from closing the sheet.
  final chosen = await showModalBottomSheet<(T,)>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: context.colors.background,
    builder: (ctx) => Directionality(
      textDirection: ref.read(appLanguageEnumProvider).direction,
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final option in options)
                ListTile(
                  title: Text(label(option)),
                  trailing: option == current
                      ? Icon(Icons.check, color: context.colors.primary)
                      : null,
                  onTap: () => Navigator.pop(ctx, (option,)),
                ),
            ],
          ),
        ),
      ),
    ),
  );
  if (chosen != null) onChosen(chosen.$1);
}

String _candlesLabel(AppStrings s, int? minutes) => minutes == null
    ? s.t('candles_by_place')
    : s.t('candles_minutes').replaceFirst('{count}', '$minutes');

String _havdalahLabel(AppStrings s, HavdalahTime time) => switch (time) {
      HavdalahTime.degrees8Point5 => s.t('havdalah_stars'),
      HavdalahTime.minutes72 => s.t('havdalah_rabbeinu_tam'),
      _ => s
          .t('havdalah_minutes')
          .replaceFirst('{count}', '${time.minutesAfterSunset}'),
    };

/// Opens the mail app; without one, copies the address. The subject names the
/// version and the nusach, which are needed to find the text in question.
Future<void> _writeToUs(
    BuildContext context, WidgetRef ref, AppStrings s) async {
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

/// User preferences screen. Every change writes through to
/// SharedPreferences immediately via the persistent providers.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key, this.onBack});

  /// When provided, a back arrow is shown that returns to the screen the user
  /// came from (e.g. the prayer they were reading) without re-selecting a tab.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nusach = ref.watch(nusachProvider);
    final gender = ref.watch(userGenderProvider);
    final withMinyan = ref.watch(withMinyanProvider);
    final purimDate = ref.watch(purimDateProvider);
    final candleMinutes = ref.watch(candleLightingMinutesProvider);
    final havdalahTime = ref.watch(havdalahTimeProvider);
    final fontFactor = ref.watch(fontSizeFactorProvider);
    final font = ref.watch(prayerFontInUseProvider);
    final showLabels = ref.watch(showSegmentLabelsProvider);
    final city = ref.watch(selectedCityProvider);
    final locationMode = ref.watch(locationModeProvider);
    final language = ref.watch(appLanguageProvider);
    final lang = ref.watch(appLanguageEnumProvider);
    final s = ref.watch(appStringsProvider);
    // Tallit / kohanim toggles are now inline in the prayer screen.

    return Directionality(
      textDirection: lang.direction,
      child: Scaffold(
        backgroundColor: context.colors.background,
        appBar: AppBar(
          leading: onBack == null
              ? null
              : IconButton(
                  icon: const BackButtonIcon(),
                  onPressed: onBack,
                ),
          title: Text(s.t('tab_settings')),
        ),
        body: ListView(
          padding: pageInsets(context, padding: const EdgeInsets.only(bottom: 24)),
          children: [
            _SectionHeader(title: s.t('section_nusach')),
            RadioListTile<String>(
              value: 'edot_mizrach',
              groupValue: nusach,
              title: Text(s.t('nusach_edot_mizrach')),
              onChanged: (v) =>
                  ref.read(nusachProvider.notifier).set(v ?? 'edot_mizrach'),
            ),
            RadioListTile<String>(
              value: 'sfard',
              groupValue: nusach,
              title: Text(s.t('nusach_sfard')),
              onChanged: (v) =>
                  ref.read(nusachProvider.notifier).set(v ?? 'sfard'),
            ),
            RadioListTile<String>(
              value: 'ashkenaz',
              groupValue: nusach,
              title: Text(s.t('nusach_ashkenaz')),
              onChanged: (v) =>
                  ref.read(nusachProvider.notifier).set(v ?? 'ashkenaz'),
            ),
            RadioListTile<String>(
              value: 'chabad',
              groupValue: nusach,
              title: Text(s.t('nusach_chabad')),
              onChanged: (v) =>
                  ref.read(nusachProvider.notifier).set(v ?? 'chabad'),
            ),
            _SectionHeader(title: s.t('section_davener')),
            SwitchListTile(
              title: Text(s.t('i_am_woman')),
              value: gender == Gender.female,
              activeColor: context.colors.primary,
              onChanged: (isFemale) => ref
                  .read(userGenderProvider.notifier)
                  .set(isFemale ? Gender.female : Gender.male),
            ),
            SwitchListTile(
              title: Text(s.t('with_minyan')),
              value: withMinyan,
              onChanged: (v) => ref.read(withMinyanProvider.notifier).set(v),
            ),
            ListTile(
              leading: Icon(Icons.healing_outlined,
                  color: context.colors.primary),
              title: Text(s.t('sick_prayer')),
              subtitle: Text(s.t('sick_prayer_sub')),
              trailing:
                  Icon(Icons.chevron_right, color: context.colors.primary),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SickPrayerScreen(),
                ),
              ),
            ),
            ListTile(
              leading: Icon(Icons.local_fire_department_outlined,
                  color: context.colors.primary),
              title: Text(s.t('yahrzeits')),
              subtitle: Text(s.t('yahrzeits_sub')),
              trailing:
                  Icon(Icons.chevron_right, color: context.colors.primary),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const YahrzeitsScreen(),
                ),
              ),
            ),
            _SectionHeader(title: s.t('section_zmanim_location')),
            SwitchListTile(
              title: Text(s.t('use_gps')),
              subtitle: Text(s.t('use_gps_sub')),
              value: locationMode == 'gps',
              activeColor: context.colors.primary,
              onChanged: (v) {
                ref.read(locationModeProvider.notifier).set(v ? 'gps' : 'city');
                if (v) ref.invalidate(currentLocationProvider);
              },
            ),
            if (locationMode != 'gps')
              ListTile(
                leading: Icon(Icons.location_city_outlined,
                    color: context.colors.primary),
                title: Text(s.t('city_for_times')),
                subtitle: Text(city.name),
                trailing:
                    Icon(Icons.chevron_right, color: context.colors.primary),
                onTap: () => _pickCity(context, ref, city.id),
              ),
            // Which day is Purim depends on the city.
            ListTile(
              leading: Icon(Icons.celebration_outlined,
                  color: context.colors.primary),
              title: Text(s.t('section_purim')),
              subtitle: Text(s.t(_purimKey(purimDate))),
              trailing:
                  Icon(Icons.chevron_right, color: context.colors.primary),
              onTap: () => _pickOne(
                context,
                ref,
                options: PurimDate.values,
                current: purimDate,
                label: (d) => s.t(_purimKey(d)),
                onChosen: ref.read(purimDateProvider.notifier).set,
              ),
            ),
            _SectionHeader(title: s.t('section_shabbat_times')),
            ListTile(
              leading: Icon(Icons.local_fire_department_outlined,
                  color: context.colors.primary),
              title: Text(s.t('candle_lighting')),
              subtitle: Text(_candlesLabel(s, candleMinutes)),
              trailing:
                  Icon(Icons.chevron_right, color: context.colors.primary),
              onTap: () => _pickOne<int?>(
                context,
                ref,
                options: const [null, ...City.candleLightingChoices],
                current: candleMinutes,
                label: (m) => _candlesLabel(s, m),
                onChosen: ref.read(candleLightingMinutesProvider.notifier).set,
              ),
            ),
            ListTile(
              leading: Icon(Icons.auto_awesome_outlined,
                  color: context.colors.primary),
              title: Text(s.t('havdalah_time')),
              subtitle: Text([
                _havdalahLabel(s, havdalahTime),
                if (!ref.watch(isInIsraelProvider) &&
                    havdalahTime.minutesAfterSunset != null)
                  s.t('havdalah_abroad'),
              ].join('\n')),
              trailing:
                  Icon(Icons.chevron_right, color: context.colors.primary),
              onTap: () => _pickOne(
                context,
                ref,
                options: HavdalahTime.values,
                current: havdalahTime,
                label: (h) => _havdalahLabel(s, h),
                onChosen: ref.read(havdalahTimeProvider.notifier).set,
              ),
            ),
            _SectionHeader(title: s.t('reminders')),
            ListTile(
              leading: Icon(Icons.notifications_outlined,
                  color: context.colors.primary),
              title: Text(s.t('reminders')),
              subtitle: Text(s.t('reminders_sub')),
              trailing:
                  Icon(Icons.chevron_right, color: context.colors.primary),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RemindersScreen(),
                ),
              ),
            ),
            ListTile(
              leading: Icon(Icons.menu_book_outlined,
                  color: context.colors.primary),
              title: Text(s.t('avot_season')),
              subtitle: Text(
                  s.t('avot_${ref.watch(avotSeasonInForceProvider).name}')),
              trailing:
                  Icon(Icons.chevron_right, color: context.colors.primary),
              onTap: () => _pickOne(
                context,
                ref,
                options: AvotSeason.values,
                current: ref.read(avotSeasonInForceProvider),
                label: (a) => s.t('avot_${a.name}'),
                onChosen: ref.read(avotSeasonProvider.notifier).set,
              ),
            ),
            _SectionHeader(title: s.t('section_reading')),
            SwitchListTile(
              title: Text(s.t('keep_screen_on')),
              value: ref.watch(keepScreenOnProvider),
              onChanged: (v) => ref.read(keepScreenOnProvider.notifier).set(v),
            ),
            SwitchListTile(
              title: Text(s.t('auto_scroll')),
              subtitle: Text(s.t('auto_scroll_sub')),
              value: ref.watch(autoScrollEnabledProvider),
              onChanged: (v) =>
                  ref.read(autoScrollEnabledProvider.notifier).set(v),
            ),
            SwitchListTile(
              title: Text(s.t('show_labels')),
              value: showLabels,
              onChanged: (v) =>
                  ref.read(showSegmentLabelsProvider.notifier).set(v),
            ),
            _SectionHeader(title: s.t('section_font')),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Text('א', style: TextStyle(fontSize: 14)),
                  Expanded(
                    child: Slider(
                      value: fontFactor,
                      min: AppDimens.fontFactorMin,
                      max: AppDimens.fontFactorMax,
                      divisions: AppDimens.fontFactorDivisions,
                      label: '${(fontFactor * 100).round()}%',
                      activeColor: context.colors.primary,
                      onChanged: (v) =>
                          ref.read(fontSizeFactorProvider.notifier).set(v),
                    ),
                  ),
                  const Text('א', style: TextStyle(fontSize: 22)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: context.colors.border),
                  borderRadius: BorderRadius.circular(8),
                  color: context.colors.background,
                ),
                child: PrayerFontSample(font, size: 22 * fontFactor),
              ),
            ),
            ListTile(
              leading: Icon(Icons.auto_stories_outlined,
                  color: context.colors.primary),
              title: Text(s.t('page_design')),
              subtitle:
                  Text(s.t('design_${ref.watch(pageDesignProvider).name}')),
              trailing:
                  Icon(Icons.chevron_right, color: context.colors.primary),
              onTap: () => _pickOne(
                context,
                ref,
                options: PageDesign.values,
                current: ref.read(pageDesignProvider),
                label: (d) => s.t('design_${d.name}'),
                onChosen: ref.read(pageDesignProvider.notifier).set,
              ),
            ),
            ListTile(
              leading: Icon(Icons.text_fields, color: context.colors.primary),
              title: Text(s.t('prayer_font')),
              subtitle: Text(s.t('font_${font.name}')),
              trailing:
                  Icon(Icons.chevron_right, color: context.colors.primary),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const PrayerFontScreen())),
            ),
            _SectionHeader(title: s.t('section_display')),
            for (final mode in const [
              ThemeMode.light,
              ThemeMode.dark,
              ThemeMode.system,
            ])
              RadioListTile<String>(
                value: mode.name,
                groupValue: ref.watch(themeModeProvider),
                title: Text(s.t('theme_${mode.name}')),
                onChanged: (v) =>
                    ref.read(themeModeProvider.notifier).set(v ?? 'light'),
              ),
            ListTile(
              leading: const _ColorDots(),
              title: Text(s.t('color_theme')),
              subtitle: Text(s.t(
                  'colors_${ColorTheme.byName(ref.watch(colorThemeProvider)).name}')),
              trailing: Icon(Icons.chevron_right, color: context.colors.primary),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const ColorThemeScreen())),
            ),
            const SizedBox(height: 8),
            _SectionHeader(title: s.t('section_language')),
            for (final l in AppLanguage.values)
              RadioListTile<String>(
                value: l.code,
                groupValue: language,
                title: Text(l.nativeName, textDirection: l.direction),
                onChanged: (v) => ref
                    .read(appLanguageProvider.notifier)
                    .set(v ?? AppLanguage.hebrew.code),
              ),
            const SizedBox(height: 8),
            _SectionHeader(title: s.t('section_contact')),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: OutlinedButton.icon(
                icon: const Icon(Icons.mail_outline),
                label: Text(s.t('contact_send')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: context.colors.primary,
                  side: BorderSide(color: context.colors.primary),
                  minimumSize: const Size.fromHeight(44),
                ),
                onPressed: () => _writeToUs(context, ref, s),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SelectableText(
                AppConfig.contactEmail,
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                style: TextStyle(
                    fontSize: 16, color: context.colors.textSecondary),
              ),
            ),
            if (ref.watch(storeRatingProvider).isOffered)
              ListTile(
                leading: Icon(Icons.star_outline, color: context.colors.primary),
                title: Text(s.t('rate_app')),
                subtitle: Text(s.t('rate_app_note')),
                onTap: () => ref.read(storeRatingProvider).openStorePage(),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
              child: Text(
                s.t('text_credits'),
                style: TextStyle(
                    fontSize: 14, color: context.colors.textSecondary),
              ),
            ),
            const SizedBox(height: 24),
            if (kDebugMode) _DevDateTimePanel(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _DevDateTimePanel extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final override = ref.watch(devDateTimeOverrideProvider);
    final displayDt = override ?? DateTime.now();

    Future<void> pickDate() async {
      final picked = await showDatePicker(
        context: context,
        initialDate: displayDt,
        firstDate: DateTime(2020),
        lastDate: DateTime(2035),
        locale: const Locale('he'),
      );
      if (picked == null) return;
      ref.read(devDateTimeOverrideProvider.notifier).state = DateTime(
        picked.year,
        picked.month,
        picked.day,
        displayDt.hour,
        displayDt.minute,
      );
    }

    Future<void> pickTime() async {
      final picked = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: displayDt.hour, minute: displayDt.minute),
      );
      if (picked == null) return;
      ref.read(devDateTimeOverrideProvider.notifier).state = DateTime(
        displayDt.year,
        displayDt.month,
        displayDt.day,
        picked.hour,
        picked.minute,
      );
    }

    final dateStr = '${displayDt.day.toString().padLeft(2, '0')}/'
        '${displayDt.month.toString().padLeft(2, '0')}/'
        '${displayDt.year}';
    final timeStr = '${displayDt.hour.toString().padLeft(2, '0')}:'
        '${displayDt.minute.toString().padLeft(2, '0')}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(height: 1, color: context.colors.border),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
          child: Row(
            children: [
              Icon(Icons.bug_report, size: 16, color: context.colors.primary),
              SizedBox(width: 6),
              Text(
                'כלי פיתוח — תאריך ושעה',
                style: TextStyle(
                  color: context.colors.primary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            override == null ? 'זמן אמיתי (ללא דריסה)' : 'דריסה פעילה',
            style: TextStyle(
              fontSize: 12,
              color: override == null ? context.colors.textSecondary : context.colors.primary,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.calendar_today, size: 16),
                label: Text(dateStr),
                onPressed: pickDate,
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.access_time, size: 16),
                label: Text(timeStr),
                onPressed: pickTime,
              ),
              if (override != null)
                OutlinedButton.icon(
                  icon: const Icon(Icons.restore, size: 16),
                  label: const Text('איפוס'),
                  onPressed: () => ref
                      .read(devDateTimeOverrideProvider.notifier)
                      .state = null,
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 6),
      child: Text(
        title,
        style: TextStyle(
          color: context.colors.primary,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// The colours in use, beside the tile that changes them.
class _ColorDots extends StatelessWidget {
  const _ColorDots();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.primary,
        shape: BoxShape.circle,
        border: Border.all(color: colors.border, width: 3),
      ),
      child: CircleAvatar(radius: 7, backgroundColor: colors.onPrimary),
    );
  }
}
