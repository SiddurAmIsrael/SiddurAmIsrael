import 'package:flutter/material.dart';

/// The app's colour palette: the single source of truth for the UI, in a
/// light version (the default) and a dark one for reading at night. Widgets
/// read it with `context.colors`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.primary,
    required this.onPrimary,
    required this.onPrimaryTrack,
    required this.prayerText,
    required this.rubric,
    required this.seasonal,
    required this.iconMuted,
    required this.ringRemaining,
    required this.background,
    required this.surface,
    required this.seasonalSurface,
    required this.border,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.error,
  });

  /// White pages with [ink], and cards and lines in light shades of [tint].
  factory AppColors.day({
    required Color ink,
    required Color onInk,
    required Color tint,
  }) {
    const white = Color(0xFFFFFFFF);
    return AppColors(
      primary: ink,
      onPrimary: onInk,
      onPrimaryTrack: _mix(ink, onInk, 0.3),
      prayerText: _mix(ink, const Color(0xFF000000), 0.35),
      rubric: const Color(0xFF666666),
      seasonal: light.seasonal,
      iconMuted: _mix(ink, white, 0.48),
      ringRemaining: _mix(tint, white, 0.45),
      background: white,
      surface: _mix(tint, white, 0.88),
      seasonalSurface: light.seasonalSurface,
      border: _mix(tint, white, 0.62),
      divider: _mix(tint, white, 0.78),
      textPrimary: ink,
      textSecondary: _mix(ink, const Color(0xFF6B6B6B), 0.45),
      error: light.error,
    );
  }

  /// Near-black pages with light [ink] and a trace of [tint].
  factory AppColors.night({required Color ink, required Color tint}) {
    const black = Color(0xFF0C0C0D), white = Color(0xFFFFFFFF);
    return AppColors(
      primary: ink,
      onPrimary: _mix(ink, black, 0.9),
      onPrimaryTrack: _mix(ink, black, 0.4),
      prayerText: _mix(ink, white, 0.75),
      rubric: const Color(0xFFABABAB),
      seasonal: dark.seasonal,
      iconMuted: _mix(ink, black, 0.5),
      ringRemaining: _mix(ink, black, 0.7),
      background: _mix(tint, black, 0.96),
      surface: _mix(tint, black, 0.86),
      seasonalSurface: dark.seasonalSurface,
      border: _mix(tint, black, 0.7),
      divider: _mix(tint, black, 0.8),
      textPrimary: _mix(ink, white, 0.5),
      textSecondary: _mix(ink, const Color(0xFFB8B8B8), 0.6),
      error: dark.error,
    );
  }

  static Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;

  /// White pages, navy ink.
  static const light = AppColors(
    primary: Color(0xFF102A63),
    onPrimary: Color(0xFFFFFFFF),
    onPrimaryTrack: Color(0xFF47608F),
    prayerText: Color(0xFF0B1F4D),
    rubric: Color(0xFF5E6675),
    seasonal: Color(0xFF9A4A00),
    iconMuted: Color(0xFF7E8DB3),
    ringRemaining: Color(0xFF9DB0D8),
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFEEF2FA),
    seasonalSurface: Color(0xFFFDF1E3),
    border: Color(0xFFD5DDEE),
    divider: Color(0xFFE4E9F4),
    textPrimary: Color(0xFF102A63),
    textSecondary: Color(0xFF4F618C),
    error: Color(0xFFB3261E),
  );

  /// Night: a near-black navy page with soft light ink.
  static const dark = AppColors(
    primary: Color(0xFFA9C1F7),
    onPrimary: Color(0xFF0B1530),
    onPrimaryTrack: Color(0xFF6C83B5),
    prayerText: Color(0xFFE3E9F6),
    rubric: Color(0xFF9DA7BC),
    seasonal: Color(0xFFF2B56B),
    iconMuted: Color(0xFF6F7E9F),
    ringRemaining: Color(0xFF3B4C74),
    background: Color(0xFF0B1120),
    surface: Color(0xFF172038),
    seasonalSurface: Color(0xFF2B2318),
    border: Color(0xFF2A3656),
    divider: Color(0xFF202B47),
    textPrimary: Color(0xFFDCE5FA),
    textSecondary: Color(0xFFA3B1CF),
    error: Color(0xFFF2B8B5),
  );

  /// Icons, headings, filled controls and the current prayer.
  final Color primary;

  /// Text and icons on a [primary] surface.
  final Color onPrimary;

  /// Unfilled progress track on a [primary] surface.
  final Color onPrimaryTrack;

  final Color prayerText;

  /// Instructions inside a prayer.
  final Color rubric;

  /// Passages said only because of today's date.
  final Color seasonal;

  /// Icons of the bottom-menu tabs that are not open.
  final Color iconMuted;

  /// The part of the compass ring still left to turn.
  final Color ringRemaining;

  /// The page behind every screen.
  final Color background;

  /// Cards, panels and round buttons on the page.
  final Color surface;

  /// Card that lists today's additions.
  final Color seasonalSurface;

  final Color border;
  final Color divider;
  final Color textPrimary;
  final Color textSecondary;
  final Color error;

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

extension AppColorsContext on BuildContext {
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;
}
