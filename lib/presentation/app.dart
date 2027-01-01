import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/presentation/app_shell.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_locale.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/pages/setup/setup_screen.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_theme.dart';
import 'package:siddur_am_israel_chai/presentation/theme/color_theme.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/dev_overlay.dart';

class SmartSiddurApp extends ConsumerWidget {
  const SmartSiddurApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Interface language drives the framework chrome's locale & direction.
    // Prayer texts remain Hebrew/RTL regardless (enforced per prayer screen).
    final language = ref.watch(appLanguageEnumProvider);
    final colors = ColorTheme.byName(ref.watch(colorThemeProvider));
    return MaterialApp(
      title: 'סידור חכם',
      debugShowCheckedModeBanner: false,
      locale: language.locale,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLanguage.supportedLocales,
      theme: AppTheme.light(colors),
      darkTheme: AppTheme.dark(colors),
      themeMode: ThemeMode.values.byName(ref.watch(themeModeProvider)),
      home: ref.watch(isSetupDoneProvider)
          ? const DevOverlay(child: AppShell())
          : const SetupScreen(),
    );
  }
}
