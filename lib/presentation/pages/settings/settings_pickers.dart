import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/core/data/cities.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';

const nusachChoices = ['edot_mizrach', 'sfard', 'ashkenaz', 'chabad'];

/// Bottom sheet to choose the city used for the calendar's zmanim.
Future<void> pickCity(
  BuildContext context,
  WidgetRef ref,
  String currentId,
) async {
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
              child: Text(
                s.t('choose_city'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: context.colors.primary,
                ),
              ),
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

/// Bottom sheet to choose one of [options].
Future<void> pickOne<T>(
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
