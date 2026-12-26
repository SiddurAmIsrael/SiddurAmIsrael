import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/layout/page_width.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/theme/color_theme.dart';

/// Where the colours of the app are chosen. The app changes as soon as a card
/// is tapped.
class ColorThemeScreen extends ConsumerWidget {
  const ColorThemeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final current = ColorTheme.byName(ref.watch(colorThemeProvider));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: ref.watch(appLanguageEnumProvider).direction,
      child: Scaffold(
        appBar: AppBar(title: Text(s.t('color_theme'))),
        body: GridView(
          padding: pageInsets(context, padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), width: widePage),
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 220,
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            mainAxisExtent: 76 + MediaQuery.textScalerOf(context).scale(66),
          ),
          children: [
            for (final theme in ColorTheme.values)
              _ThemeCard(
                name: s.t('colors_${theme.name}'),
                colors: isDark ? theme.dark : theme.light,
                isSelected: theme == current,
                onTap: () =>
                    ref.read(colorThemeProvider.notifier).set(theme.name),
              ),
          ],
        ),
      ),
    );
  }
}

/// A small page in the colours of one set.
class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.name,
    required this.colors,
    required this.isSelected,
    required this.onTap,
  });

  final String name;
  final AppColors colors;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: colors.background,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: isSelected ? colors.primary : colors.border,
            width: isSelected ? 3 : 1.5,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Container(
                  color: colors.primary,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    name,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      color: colors.onPrimary,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    for (final color in [colors.ringRemaining, colors.surface])
                      Container(
                        width: 26,
                        height: 26,
                        margin: const EdgeInsetsDirectional.only(end: 6),
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(color: colors.border),
                        ),
                      ),
                    const Spacer(),
                    Icon(
                      isSelected ? Icons.check_circle : Icons.circle_outlined,
                      size: 26,
                      color: isSelected ? colors.primary : colors.iconMuted,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
