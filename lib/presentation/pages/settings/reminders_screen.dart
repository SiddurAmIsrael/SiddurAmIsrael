import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/domain/entities/reminder.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/layout/page_width.dart';
import 'package:siddur_am_israel_chai/presentation/providers/device_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_theme.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/menu_tile.dart';

/// Which reminders to get, and how long ahead.
class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  Future<void> _toggle(BuildContext context, WidgetRef ref, ReminderKind kind,
      {required bool isOn}) async {
    final messenger = ScaffoldMessenger.of(context);
    final blocked = ref.read(appStringsProvider).t('reminders_blocked');
    final isDone = await ref
        .read(reminderSettingsProvider.notifier)
        .toggle(kind, isOn: isOn);
    if (!isDone) messenger.showSnackBar(SnackBar(content: Text(blocked)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final settings = ref.watch(reminderSettingsProvider);
    final colors = context.colors;

    return Directionality(
      textDirection: ref.watch(appLanguageEnumProvider).direction,
      child: Scaffold(
        appBar: AppBar(title: Text(s.t('reminders'))),
        body: ListView(
          padding: pageInsets(context, padding: const EdgeInsets.fromLTRB(20, 8, 20, 24)),
          children: [
            for (final kind in ReminderKind.values)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  s.t('reminder_${kind.name}'),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700),
                ),
                subtitle: Text(s.t('reminder_${kind.name}_sub'),
                    style: const TextStyle(fontSize: 15)),
                value: settings.enabled.contains(kind),
                onChanged: (v) => _toggle(context, ref, kind, isOn: v),
              ),
            MenuHeading(s.t('reminder_lead')),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final minutes in ReminderSettings.leadChoices)
                  ChoiceChip(
                    showCheckmark: false,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 10),
                    label: Text(s
                        .t('reminder_minutes')
                        .replaceFirst('{count}', '$minutes')),
                    labelStyle: TextStyle(
                      fontFamily: AppTheme.uiFont,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: minutes == settings.leadMinutes
                          ? colors.onPrimary
                          : colors.primary,
                    ),
                    selectedColor: colors.primary,
                    backgroundColor: colors.surface,
                    side: BorderSide.none,
                    selected: minutes == settings.leadMinutes,
                    onSelected: (_) => ref
                        .read(reminderSettingsProvider.notifier)
                        .setLead(minutes),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              s.t('reminders_note'),
              style: TextStyle(fontSize: 15, color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
