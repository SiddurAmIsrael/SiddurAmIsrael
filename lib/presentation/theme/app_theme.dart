import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/theme/color_theme.dart';

/// The app-wide theme in the colours the user chose: white pages, and a dark
/// version for the night.
abstract final class AppTheme {
  static const String uiFont = 'Assistant';

  /// The font of the prayer text.
  static const String prayerFont = 'NotoSerifHebrew';

  /// Status-bar icons that read on the page of [brightness].
  static SystemUiOverlayStyle systemBars(Brightness brightness) {
    final icons =
        brightness == Brightness.light ? Brightness.dark : Brightness.light;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: icons,
      statusBarBrightness: brightness,
      systemNavigationBarIconBrightness: icons,
    );
  }

  static ThemeData light([ColorTheme colors = ColorTheme.israel]) =>
      _build(colors.light, Brightness.light);

  static ThemeData dark([ColorTheme colors = ColorTheme.israel]) =>
      _build(colors.dark, Brightness.dark);

  static ThemeData _build(AppColors colors, Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: colors.primary,
      brightness: brightness,
      primary: colors.primary,
      onPrimary: colors.onPrimary,
      surface: colors.background,
      onSurface: colors.textPrimary,
      onSurfaceVariant: colors.textSecondary,
      outline: colors.textSecondary,
      outlineVariant: colors.border,
    );
    return ThemeData(
      useMaterial3: true,
      fontFamily: uiFont,
      extensions: [colors],
      colorScheme: scheme,
      scaffoldBackgroundColor: colors.background,
      dividerColor: colors.border,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        systemOverlayStyle: systemBars(brightness),
        titleTextStyle: TextStyle(
          fontFamily: uiFont,
          color: colors.textPrimary,
          fontSize: 24,
          fontWeight: FontWeight.w800,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontFamily: uiFont,
          color: colors.textPrimary,
          fontSize: 22,
          fontWeight: FontWeight.w800,
        ),
        contentTextStyle: TextStyle(
          fontFamily: uiFont,
          color: colors.textPrimary,
          fontSize: 17,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 32,
            color: states.contains(WidgetState.selected)
                ? colors.primary
                : colors.iconMuted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: uiFont,
            fontSize: 14,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? colors.primary : colors.textSecondary,
          );
        }),
      ),
    );
  }
}
