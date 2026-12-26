import 'package:flutter/material.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';

/// The colour sets the user can choose from. Each one has a day palette on a
/// white page and a night palette on a dark one.
enum ColorTheme {
  israel,

  /// Plain black on white, as in print.
  blackWhite(ink: 0xFF000000, tint: 0xFF7A7A7A, night: 0xFFFFFFFF),
  green(ink: 0xFF0B5A33, tint: 0xFF0B7A43, night: 0xFF8FD6AE),
  yellowBlack(
    ink: 0xFF151515,
    onInk: 0xFFFFD91A,
    tint: 0xFFFFD21A,
    night: 0xFFFFD91A,
  ),
  blueYellow(
    ink: 0xFF0A3C99,
    onInk: 0xFFFFE21A,
    tint: 0xFFFFDC1A,
    night: 0xFFFFE04A,
    nightTint: 0xFF2F62D6,
  ),
  red(ink: 0xFFB3131B, tint: 0xFFD0222B, night: 0xFFFFA8A5),
  orangeBlack(
    ink: 0xFF1C1713,
    onInk: 0xFFFF9A2E,
    tint: 0xFFFF8A1F,
    night: 0xFFFFAA55,
  ),
  idf(ink: 0xFF46502A, onInk: 0xFFF4F0DC, tint: 0xFF8A8F55, night: 0xFFC9CF9A),
  jerusalemOfGold(
    ink: 0xFF6E4B12,
    onInk: 0xFFFFE9B0,
    tint: 0xFFD9A93A,
    night: 0xFFEBC673,
  ),
  techeletArgaman(ink: 0xFF5A1F6E, tint: 0xFF2F8FD8, night: 0xFFD9B0EA),
  kinneret(ink: 0xFF08606E, tint: 0xFF1FA5B5, night: 0xFF86D6E0),
  negev(ink: 0xFF8A3F1D, onInk: 0xFFFFF3E2, tint: 0xFFD98B4B, night: 0xFFF0B48A),
  sevenSpecies(ink: 0xFF6B1230, tint: 0xFF7C8F3A, night: 0xFFF0A9BE);

  const ColorTheme({
    this.ink,
    this.onInk = 0xFFFFFFFF,
    this.tint,
    this.night,
    this.nightTint,
  });

  /// Headings, icons and filled controls by day.
  final int? ink;

  /// What is written on [ink].
  final int onInk;

  /// The second colour: cards, lines and progress.
  final int? tint;

  /// Headings, icons and filled controls by night.
  final int? night;

  /// The second colour by night, where [tint] is not the one to use.
  final int? nightTint;

  /// The set saved as [name], or the default for an unknown one.
  static ColorTheme byName(String name) =>
      values.firstWhere((t) => t.name == name, orElse: () => israel);

  AppColors get light {
    final ink = this.ink, tint = this.tint;
    if (ink == null || tint == null) return AppColors.light;
    return AppColors.day(
      ink: Color(ink),
      onInk: Color(onInk),
      tint: Color(tint),
    );
  }

  AppColors get dark {
    final ink = night, tint = nightTint ?? this.tint;
    if (ink == null || tint == null) return AppColors.dark;
    return AppColors.night(ink: Color(ink), tint: Color(tint));
  }
}
