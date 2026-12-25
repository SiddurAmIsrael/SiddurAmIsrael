/// Centralized layout / sizing constants for the presentation layer.
abstract final class AppDimens {
  // ── Prayer font scaling ─────────────────────────────────────────────────
  // Shared by the FontSizeFab (+/- buttons) and the Settings slider so the
  // bounds stay in lockstep.
  static const double fontFactorMin = 0.6;
  static const double fontFactorMax = 1.6;
  static const double fontFactorStep = 0.1;
  static const int fontFactorDivisions = 10;

  // ── Automatic scrolling ──
  static const int autoScrollSpeedMin = 1;
  static const int autoScrollSpeedMax = 10;

  /// Level 3 reads about 25 lines a minute. Larger text fills more lines, so
  /// it moves faster to keep the reading pace.
  static double autoScrollPixelsPerSecond(int level, double fontFactor) =>
      (4 + 4 * level) * fontFactor;
}
