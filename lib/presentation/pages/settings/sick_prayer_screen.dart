import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/domain/entities/tehillim_dedication.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/layout/page_width.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/reading_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/menu_tile.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/name_field.dart';

/// The sick the user prays for in the blessing of healing. The names are the
/// same ones Tehillim is said for.
class SickPrayerScreen extends ConsumerWidget {
  const SickPrayerScreen({super.key});

  void _add(WidgetRef ref, String name) {
    ref
        .read(dedicationsProvider.notifier)
        .add(TehillimDedication(name: name, kind: DedicationKind.refua));
    // A name written here is meant for the prayer.
    ref.read(prayForSickProvider.notifier).set(true);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final sick = ref
        .watch(dedicationsProvider)
        .where((d) => d.kind == DedicationKind.refua);

    return Scaffold(
      appBar: AppBar(title: Text(s.t('sick_prayer'))),
      body: ListView(
        padding: pageInsets(context, padding: const EdgeInsets.fromLTRB(20, 12, 20, 24)),
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(s.t('sick_prayer_on')),
            subtitle: Text(s.t('sick_prayer_on_sub')),
            value: ref.watch(prayForSickProvider),
            onChanged: ref.read(prayForSickProvider.notifier).set,
          ),
          if (ref.watch(nusachProvider) == 'edot_mizrach')
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(s.t('sick_prayer_self')),
              subtitle: Text(s.t('sick_prayer_self_sub')),
              value: ref.watch(prayForOwnRecoveryProvider),
              onChanged: ref.read(prayForOwnRecoveryProvider.notifier).set,
            ),
          const SizedBox(height: 14),
          NameField(
            button: s.t('sick_prayer_add'),
            onName: (name) => _add(ref, name),
          ),
          if (sick.isNotEmpty) MenuHeading(s.t('sick_prayer_names')),
          for (final d in sick)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.healing_outlined,
                color: context.colors.primary,
              ),
              title: Text(
                d.name,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.close),
                tooltip: s.t('remove'),
                color: context.colors.textSecondary,
                onPressed: () =>
                    ref.read(dedicationsProvider.notifier).remove(d),
              ),
            ),
        ],
      ),
    );
  }
}
