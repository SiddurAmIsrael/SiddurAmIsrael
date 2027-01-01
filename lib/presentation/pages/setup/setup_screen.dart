import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/domain/services/service_time_resolver.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_locale.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/layout/page_width.dart';
import 'package:siddur_am_israel_chai/presentation/pages/setup/setup_steps.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_theme.dart';

/// The short setup of a new installation: language, nusach, who prays, place
/// and text. Every answer is saved at once, and can be changed in Settings.
class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key});

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen>
    with WidgetsBindingObserver {
  static const _count = 5;
  static const _nusachStep = 1;
  static const _last = _count - 1;
  static const _tallest = 900.0;

  int _step = 0;
  String? _nusach;
  bool _hasChosenLanguage = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The device may tell its language only after the app has started.
  @override
  void didChangeLocales(List<Locale>? locales) {
    if (_step > 0 || _hasChosenLanguage || (locales ?? const []).isEmpty) {
      return;
    }
    _setLanguage(AppLanguage.ofDevice(locales!));
  }

  void _setLanguage(AppLanguage language) =>
      ref.read(appLanguageProvider.notifier).set(language.code);

  void _next() => _step == _last ? _finish() : setState(() => _step++);

  void _back() => setState(() => _step--);

  void _finish() {
    // It tells which nusach is shown, which was just chosen.
    ref.read(hasSeenSettingsBannerProvider.notifier).set(true);
    ref.read(isSetupDoneProvider.notifier).set(true);
  }

  String _nextLabel(AppStrings s) {
    if (_step == 0) return s.t('setup_start');
    if (_step < _last) return s.t('setup_next');
    final service = switch (ref.watch(currentServiceProvider)) {
      PrayerService.shacharit => 'shacharit',
      PrayerService.mincha => 'mincha',
      PrayerService.maariv => 'maariv',
    };
    return s.t('setup_open_prayer').replaceFirst('{service}', s.t(service));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final s = ref.watch(appStringsProvider);
    final page = switch (_step) {
      0 => LanguageStep(
        onChosen: (language) {
          _hasChosenLanguage = true;
          _setLanguage(language);
        },
      ),
      _nusachStep => NusachStep(
        chosen: _nusach,
        onChosen: (nusach) {
          ref.read(nusachProvider.notifier).set(nusach);
          setState(() => _nusach = nusach);
        },
      ),
      2 => const PrayerStep(),
      3 => const PlaceStep(),
      _ => const ReadingStep(),
    };
    EdgeInsets margins(EdgeInsets padding) =>
        pageInsets(context, padding: padding, width: 560);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemBars(Theme.of(context).brightness),
      child: PopScope(
        canPop: _step == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back();
        },
        child: Directionality(
          textDirection: s.language.direction,
          child: Scaffold(
            body: SafeArea(
              // On an iPad the button stays near what it belongs to.
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: _tallest),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: margins(const EdgeInsets.fromLTRB(8, 8, 8, 0)),
                        child: _TopBar(
                          step: _step,
                          count: _count,
                          onBack: _step == 0 ? null : _back,
                          // Only the nusach has no answer to fall back on.
                          onSkip: _step > _nusachStep && _step < _last
                              ? _finish
                              : null,
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          // Each step starts at its top.
                          key: ValueKey(_step),
                          padding: margins(
                            const EdgeInsets.fromLTRB(20, 20, 20, 16),
                          ),
                          child: page,
                        ),
                      ),
                      Padding(
                        padding: margins(
                          const EdgeInsets.fromLTRB(20, 8, 20, 16),
                        ),
                        child: FilledButton(
                          onPressed: _step == _nusachStep && _nusach == null
                              ? null
                              : _next,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(56),
                            disabledBackgroundColor: colors.border,
                            disabledForegroundColor: colors.textSecondary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            textStyle: const TextStyle(
                              fontFamily: AppTheme.uiFont,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          child: Text(
                            _nextLabel(s),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The way back, how far the setup is, and the way out.
class _TopBar extends ConsumerWidget {
  const _TopBar({
    required this.step,
    required this.count,
    required this.onBack,
    required this.onSkip,
  });

  final int step;
  final int count;
  final VoidCallback? onBack;
  final VoidCallback? onSkip;

  static const _side = 84.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final s = ref.watch(appStringsProvider);
    final onBack = this.onBack, onSkip = this.onSkip;
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          SizedBox(
            width: _side,
            child: onBack == null
                ? null
                : Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: IconButton(
                      onPressed: onBack,
                      tooltip: s.t('setup_back'),
                      icon: const Icon(Icons.arrow_back),
                      color: colors.primary,
                    ),
                  ),
          ),
          Expanded(
            child: Semantics(
              label: s
                  .t('setup_step')
                  .replaceFirst('{step}', '${step + 1}')
                  .replaceFirst('{count}', '$count'),
              child: Row(
                children: [
                  for (var i = 0; i < count; i++)
                    Expanded(
                      child: Container(
                        height: 5,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: i <= step ? colors.primary : colors.border,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: _side,
            child: onSkip == null
                ? null
                : Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: onSkip,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: FittedBox(
                        child: Text(
                          s.t('setup_skip'),
                          style: TextStyle(
                            fontSize: 17,
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
