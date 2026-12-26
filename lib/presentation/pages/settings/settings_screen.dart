import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/pages/settings/reminders_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/settings/settings_pickers.dart';
import 'package:siddur_am_israel_chai/presentation/pages/settings/settings_sections.dart';
import 'package:siddur_am_israel_chai/presentation/providers/calendar_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/rating_invitation.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/settings_card.dart';

/// User preferences: what is in use, and the way to each part. Every change
/// is saved at once.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key, this.onBack});

  /// When provided, a back arrow is shown that returns to the screen the user
  /// came from (e.g. the prayer they were reading) without re-selecting a tab.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    return SettingsPage(
      title: s.t('tab_settings'),
      onBack: onBack,
      children: [
        const _InUse(),
        const RatingInvitation(),
        const SizedBox(height: 6),
        for (final (icon, title, about, page)
            in const <(IconData, String, String, Widget)>[
              (
                Icons.menu_book_outlined,
                'section_my_prayer',
                'section_my_prayer_sub',
                PrayerSettingsPage(),
              ),
              (
                Icons.text_fields,
                'section_text_reading',
                'section_text_reading_sub',
                TextSettingsPage(),
              ),
              (
                Icons.location_on_outlined,
                'section_place_times',
                'section_place_times_sub',
                PlaceSettingsPage(),
              ),
              (
                Icons.notifications_outlined,
                'reminders',
                'reminders_sub',
                RemindersScreen(),
              ),
              (
                Icons.palette_outlined,
                'section_look',
                'section_look_sub',
                LookSettingsPage(),
              ),
              (
                Icons.mail_outline,
                'section_about',
                'section_about_sub',
                AboutSettingsPage(),
              ),
            ])
          SettingsCard(
            children: [
              SettingsRow(
                icon: icon,
                title: s.t(title),
                note: s.t(about),
                isPart: true,
                onTap: () => openSettingsPage(context, page),
              ),
            ],
          ),
        if (kDebugMode) ...[const SizedBox(height: 24), _DevDateTimePanel()],
      ],
    );
  }
}

/// The nusach, the city and the minyan in use, each changed by a tap.
class _InUse extends ConsumerWidget {
  const _InUse();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final s = ref.watch(appStringsProvider);
    final nusach = ref.watch(nusachProvider);
    final city = ref.watch(selectedCityProvider);
    final isGps = ref.watch(locationModeProvider) == 'gps';
    final withMinyan = ref.watch(withMinyanProvider);

    Widget part(String title, String value, VoidCallback onTap) => Expanded(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          child: Column(
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: colors.onPrimary),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: colors.onPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final line = VerticalDivider(width: 1, color: colors.onPrimaryTrack);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
      child: Material(
        color: colors.primary,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              part(
                s.t('in_use_nusach'),
                s.t('nusach_$nusach'),
                () => pickOne(
                  context,
                  ref,
                  options: nusachChoices,
                  current: nusach,
                  label: (n) => s.t('nusach_$n'),
                  onChosen: ref.read(nusachProvider.notifier).set,
                ),
              ),
              line,
              part(
                s.t('in_use_city'),
                isGps ? s.t('in_use_gps') : city.name,
                () => isGps
                    ? openSettingsPage(context, const PlaceSettingsPage())
                    : pickCity(context, ref, city.id),
              ),
              line,
              part(
                s.t('in_use_minyan'),
                s.t(withMinyan ? 'yes' : 'no'),
                () => ref.read(withMinyanProvider.notifier).set(!withMinyan),
              ),
            ],
          ),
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

    final dateStr =
        '${displayDt.day.toString().padLeft(2, '0')}/'
        '${displayDt.month.toString().padLeft(2, '0')}/'
        '${displayDt.year}';
    final timeStr =
        '${displayDt.hour.toString().padLeft(2, '0')}:'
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
              color: override == null
                  ? context.colors.textSecondary
                  : context.colors.primary,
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
                  onPressed: () =>
                      ref.read(devDateTimeOverrideProvider.notifier).state =
                          null,
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
