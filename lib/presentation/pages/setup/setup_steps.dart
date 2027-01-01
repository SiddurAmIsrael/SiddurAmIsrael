import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/core/data/cities.dart';
import 'package:siddur_am_israel_chai/domain/entities/city.dart';
import 'package:siddur_am_israel_chai/domain/entities/page_design.dart';
import 'package:siddur_am_israel_chai/domain/entities/user_context.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_locale.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/pages/settings/settings_pickers.dart';
import 'package:siddur_am_israel_chai/presentation/pages/settings/settings_sections.dart';
import 'package:siddur_am_israel_chai/presentation/pages/setup/setup_choices.dart';
import 'package:siddur_am_israel_chai/presentation/providers/calendar_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';

/// What a step asks, above its choices.
class _Question extends StatelessWidget {
  const _Question(this.title, {this.note, this.isCentred = false});

  final String title;
  final String? note;
  final bool isCentred;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final align = isCentred ? TextAlign.center : TextAlign.start;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: align,
              style: TextStyle(
                fontSize: 30,
                height: 1.2,
                fontWeight: FontWeight.w800,
                color: colors.textPrimary,
              ),
            ),
          ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                note!,
                textAlign: align,
                style: TextStyle(fontSize: 18, color: colors.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}

/// The name of a group of choices.
class _Group extends StatelessWidget {
  const _Group(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 8),
    child: Text(
      title,
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: context.colors.textSecondary,
      ),
    ),
  );
}

class LanguageStep extends ConsumerWidget {
  const LanguageStep({super.key, required this.onChosen});

  final ValueChanged<AppLanguage> onChosen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Image.asset(
              'assets/images/app_icon.png',
              width: 96,
              height: 96,
              excludeFromSemantics: true,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _Question(
          s.t('setup_welcome'),
          note: s.t('setup_welcome_sub'),
          isCentred: true,
        ),
        for (final language in AppLanguage.values)
          SetupChoice(
            title: language.nativeName,
            isChosen: language == s.language,
            onTap: () => onChosen(language),
          ),
      ],
    );
  }
}

class NusachStep extends ConsumerWidget {
  const NusachStep({super.key, required this.chosen, required this.onChosen});

  /// Null until one is chosen: nobody should pray in another nusach by mistake.
  final String? chosen;
  final ValueChanged<String> onChosen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Question(s.t('setup_nusach'), note: s.t('setup_nusach_sub')),
        for (final nusach in nusachChoices)
          SetupChoice(
            title: s.t('nusach_$nusach'),
            isChosen: nusach == chosen,
            onTap: () => onChosen(nusach),
          ),
      ],
    );
  }
}

class PrayerStep extends ConsumerWidget {
  const PrayerStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final gender = ref.watch(userGenderProvider);
    final withMinyan = ref.watch(withMinyanProvider);
    void setGender(Gender g) => ref.read(userGenderProvider.notifier).set(g);
    void setMinyan(bool v) => ref.read(withMinyanProvider.notifier).set(v);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Question(s.t('section_my_prayer')),
        _Group(s.t('setup_wording')),
        // The wording of Modeh Ani shows what the choice changes.
        SetupPair(
          choices: [
            (
              s.t('setup_man'),
              'מוֹדֶה אֲנִי',
              gender == Gender.male,
              () => setGender(Gender.male),
            ),
            (
              s.t('setup_woman'),
              'מוֹדָה אֲנִי',
              gender == Gender.female,
              () => setGender(Gender.female),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _Group(s.t('setup_usually')),
        SetupPair(
          choices: [
            (
              s.t('setup_minyan'),
              s.t('setup_minyan_sub'),
              withMinyan,
              () => setMinyan(true),
            ),
            (
              s.t('setup_alone'),
              s.t('setup_alone_sub'),
              !withMinyan,
              () => setMinyan(false),
            ),
          ],
        ),
      ],
    );
  }
}

class PlaceStep extends ConsumerStatefulWidget {
  const PlaceStep({super.key});

  @override
  ConsumerState<PlaceStep> createState() => _PlaceStepState();
}

class _PlaceStepState extends ConsumerState<PlaceStep> {
  static const _shown = 3;

  /// The cities offered at once: the one in use, and others of its country or
  /// of the diaspora. They keep their places when another is chosen.
  late List<City> _cities = _around(ref.read(selectedCityProvider));
  bool _hasNoGps = false;

  static List<City> _around(City city) => [
    city,
    ...kCities.where((c) => c.inIsrael == city.inIsrael && c.id != city.id),
  ].take(_shown).toList();

  Future<void> _useGps() async {
    final mode = ref.read(locationModeProvider.notifier);
    setState(() => _hasNoGps = false);
    mode.set('gps');
    ref.invalidate(currentLocationProvider);
    City? found;
    try {
      found = await ref.read(currentLocationProvider.future);
    } on Exception {
      // Treated as no location.
    }
    if (!mounted || found != null) return;
    if (ref.read(locationModeProvider) != 'gps') return; // a city was chosen
    mode.set('city');
    setState(() => _hasNoGps = true);
  }

  void _useCity(String id) {
    ref.read(selectedCityIdProvider.notifier).set(id);
    ref.read(locationModeProvider.notifier).set('city');
  }

  Future<void> _pickCity() async {
    final before = ref.read(selectedCityProvider);
    await pickCity(context, ref, before.id);
    if (!mounted) return;
    final city = ref.read(selectedCityProvider);
    if (city.id == before.id) return;
    ref.read(locationModeProvider.notifier).set('city');
    if (_cities.every((c) => c.id != city.id)) {
      setState(() => _cities = _around(city));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    final city = ref.watch(selectedCityProvider);
    final isGps = ref.watch(locationModeProvider) == 'gps';
    final location = ref.watch(currentLocationProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Question(s.t('setup_place'), note: s.t('setup_place_sub')),
        SetupChoice(
          icon: Icons.my_location,
          title: s.t('setup_gps'),
          note: s.t(
            _hasNoGps
                ? 'setup_gps_none'
                : isGps && location.valueOrNull != null
                ? 'setup_gps_found'
                : 'setup_gps_sub',
          ),
          isChosen: isGps,
          isBusy: isGps && location.isLoading,
          onTap: _useGps,
        ),
        _Group(s.t('setup_city')),
        for (final c in _cities)
          SetupChoice(
            title: c.name,
            isChosen: !isGps && c.id == city.id,
            onTap: () => _useCity(c.id),
          ),
        Center(
          child: TextButton(
            onPressed: _pickCity,
            child: Text(
              s.t('setup_more_cities'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}

class ReadingStep extends ConsumerWidget {
  const ReadingStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final design = ref.watch(pageDesignProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Question(s.t('setup_read')),
        Material(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(14),
          child: TextSizeSetting(
            sampleFont: ref.watch(prayerFontInUseProvider),
          ),
        ),
        const SizedBox(height: 8),
        _Group(s.t('page_design')),
        SetupPair(
          choices: [
            for (final d in PageDesign.values)
              (
                s.t('design_${d.name}'),
                s.t('design_${d.name}_sub'),
                d == design,
                () => ref.read(pageDesignProvider.notifier).set(d),
              ),
          ],
        ),
      ],
    );
  }
}
