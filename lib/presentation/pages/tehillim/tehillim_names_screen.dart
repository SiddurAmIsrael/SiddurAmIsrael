import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/domain/entities/tehillim_dedication.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/layout/page_width.dart';
import 'package:siddur_am_israel_chai/presentation/pages/tehillim/tehillim_reader_screen.dart';
import 'package:siddur_am_israel_chai/presentation/providers/reading_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_theme.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/menu_tile.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/name_field.dart';

/// Tehillim for a sick person or for the elevation of a soul: write the name
/// once, then open its psalms with a tap.
class TehillimNamesScreen extends ConsumerStatefulWidget {
  const TehillimNamesScreen({super.key});

  @override
  ConsumerState<TehillimNamesScreen> createState() =>
      _TehillimNamesScreenState();
}

class _TehillimNamesScreenState extends ConsumerState<TehillimNamesScreen> {
  var _kind = DedicationKind.refua;

  void _open(TehillimDedication d) => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TehillimReaderScreen(
            title: d.name,
            portion: ref.read(tehillimSelectionsProvider).forPerson(d),
            folded: ref.read(tehillimSelectionsProvider).customaryFor(d.kind),
          ),
        ),
      );

  void _add(String name) {
    final d = TehillimDedication(name: name, kind: _kind);
    ref.read(dedicationsProvider.notifier).add(d);
    _open(d);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    final saved = ref.watch(dedicationsProvider);
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(title: Text(s.t('tehillim_names'))),
      body: ListView(
        padding: pageInsets(context, padding: const EdgeInsets.fromLTRB(20, 12, 20, 24)),
        children: [
          SegmentedButton<DedicationKind>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              minimumSize: const Size(0, 48),
              textStyle: const TextStyle(
                    fontFamily: AppTheme.uiFont,
                    fontSize: 17, fontWeight: FontWeight.w700),
              selectedBackgroundColor: colors.primary,
              selectedForegroundColor: colors.onPrimary,
              foregroundColor: colors.primary,
              side: BorderSide(color: colors.border),
            ),
            segments: [
              for (final kind in DedicationKind.values)
                ButtonSegment(
                    value: kind, label: Text(s.t('tehillim_${kind.name}'))),
            ],
            selected: {_kind},
            onSelectionChanged: (v) => setState(() => _kind = v.first),
          ),
          const SizedBox(height: 14),
          NameField(button: s.t('tehillim_open'), onName: _add),
          if (saved.isNotEmpty) MenuHeading(s.t('tehillim_saved_names')),
          for (final d in saved)
            MenuTile(
              title: d.name,
              subtitle: s.t('tehillim_${d.kind.name}'),
              icon: d.kind == DedicationKind.refua
                  ? Icons.healing_outlined
                  : Icons.local_fire_department_outlined,
              trailing: IconButton(
                icon: const Icon(Icons.close),
                tooltip: s.t('remove'),
                color: colors.textSecondary,
                onPressed: () =>
                    ref.read(dedicationsProvider.notifier).remove(d),
              ),
              onTap: () => _open(d),
            ),
        ],
      ),
    );
  }
}
