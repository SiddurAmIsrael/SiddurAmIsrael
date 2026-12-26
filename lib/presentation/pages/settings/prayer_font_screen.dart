import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/layout/page_width.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/theme/prayer_font.dart';

/// Where the font of the prayers and Tehillim is chosen.
class PrayerFontScreen extends ConsumerWidget {
  const PrayerFontScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final current = PrayerFont.byName(ref.watch(prayerFontProvider));
    final factor = ref.watch(fontSizeFactorProvider);

    return Directionality(
      textDirection: ref.watch(appLanguageEnumProvider).direction,
      child: Scaffold(
        appBar: AppBar(title: Text(s.t('prayer_font'))),
        body: ListView(
          padding: pageInsets(context, padding: const EdgeInsets.fromLTRB(16, 8, 16, 24)),
          children: [
            for (final font in PrayerFont.values)
              _FontCard(
                name: s.t('font_${font.name}'),
                font: font,
                size: 22 * factor,
                isSelected: font == current,
                onTap: () =>
                    ref.read(prayerFontProvider.notifier).set(font.name),
              ),
          ],
        ),
      ),
    );
  }
}

/// A few words of a prayer in [font].
class PrayerFontSample extends StatelessWidget {
  const PrayerFontSample(this.font, {super.key, required this.size});

  final PrayerFont font;
  final double size;

  static const _text = 'מוֹדֶה אֲנִי לְפָנֶֽיךָ מֶֽלֶךְ חַי וְקַיָּם שֶׁהֶחֱזַֽרְתָּ בִּי '
      'נִשְׁמָתִי בְּחֶמְלָה רַבָּה אֱמוּנָתֶֽךָ:';

  @override
  Widget build(BuildContext context) => Text(
        font.write(_text),
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.right,
        style: TextStyle(
          fontFamily: font.family,
          fontSize: size,
          height: 1.5,
          color: context.colors.prayerText,
        ),
      );
}

class _FontCard extends StatelessWidget {
  const _FontCard({
    required this.name,
    required this.font,
    required this.size,
    required this.isSelected,
    required this.onTap,
  });

  final String name;
  final PrayerFont font;
  final double size;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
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
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: colors.primary,
                          ),
                        ),
                      ),
                      Icon(
                        isSelected ? Icons.check_circle : Icons.circle_outlined,
                        size: 26,
                        color: isSelected ? colors.primary : colors.iconMuted,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  PrayerFontSample(font, size: size),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
