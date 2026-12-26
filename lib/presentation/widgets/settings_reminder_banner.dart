import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/layout/page_width.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';

/// Slim banner shown at the top of every prayer screen on first launch.
/// Dismissible via the close icon or by tapping the Settings shortcut.
class SettingsReminderBanner extends ConsumerWidget {
  const SettingsReminderBanner({super.key, this.onOpenSettings});

  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seen = ref.watch(hasSeenSettingsBannerProvider);
    if (seen) return const SizedBox.shrink();
    final nusach = ref.watch(nusachProvider);
    final s = ref.watch(appStringsProvider);
    final lang = ref.watch(appLanguageEnumProvider);
    final notice =
        s.t('banner_nusach_notice').replaceFirst('{nusach}', s.t('nusach_$nusach'));

    void dismiss() {
      ref.read(hasSeenSettingsBannerProvider.notifier).set(true);
    }

    return Material(
      color: context.colors.surface,
      child: Padding(
        padding: pageInsets(context, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
        child: Directionality(
          textDirection: lang.direction,
          child: Row(
            children: [
              Icon(Icons.info_outline,
                  size: 18, color: context.colors.primary),
              const SizedBox(width: 8),
              // The button is under the text: beside it, large text left the
              // notice a column one letter wide.
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notice,
                      style: TextStyle(
                        fontSize: 13,
                        color: context.colors.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        dismiss();
                        onOpenSettings?.call();
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: context.colors.primary,
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 32),
                      ),
                      child: Text(s.t('open_settings'),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: dismiss,
                icon: const Icon(Icons.close, size: 18),
                color: context.colors.primary,
                tooltip: s.t('close'),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
