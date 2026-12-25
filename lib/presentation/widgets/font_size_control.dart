import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_dimens.dart';

/// The א− / א+ pill that changes the prayer text size.
class FontSizeControl extends ConsumerWidget {
  const FontSizeControl({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final factor = ref.watch(fontSizeFactorProvider);
    final s = ref.watch(appStringsProvider);

    Widget button(String text, double size, String tooltip, double delta) {
      final next = (factor + delta)
          .clamp(AppDimens.fontFactorMin, AppDimens.fontFactorMax);
      // Compare with a tolerance: repeated 0.1 steps drift in binary.
      final enabled = (next - factor).abs() > 0.001;
      return IconButton(
        tooltip: tooltip,
        constraints: const BoxConstraints(minWidth: 52, minHeight: 48),
        onPressed: enabled
            ? () => ref.read(fontSizeFactorProvider.notifier).set(next)
            : null,
        icon: Text(
          text,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            color: enabled ? context.colors.onPrimary : context.colors.onPrimaryTrack,
            fontSize: size,
            height: 1,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
    }

    return Material(
      color: context.colors.primary,
      shape: const StadiumBorder(),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button('א−', 18, s.t('font_decrease'), -AppDimens.fontFactorStep),
          button('א+', 24, s.t('font_increase'), AppDimens.fontFactorStep),
        ],
      ),
    );
  }
}
