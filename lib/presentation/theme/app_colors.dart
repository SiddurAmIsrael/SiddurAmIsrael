import 'package:flutter/material.dart';

/// Centralized brand color palette for the siddur UI — the single source of
/// truth that replaces the hardcoded `Color(0x...)` literals previously
/// scattered across the presentation layer.
///
/// Note: debug-only status colors (`dev_overlay.dart`) are intentionally kept
/// local, as they are not part of the brand palette.
abstract final class AppColors {
  // ── Israel Blue ─────────────────────────────────────────────────────────
  /// Deep navy — icons, headings, filled controls and the current prayer.
  static const Color primary = Color(0xFF102A63);
  /// Darkest navy — prayer text.
  static const Color primaryDark = Color(0xFF0B1F4D);
  /// Navy for internal section headers.
  static const Color primaryDarker = Color(0xFF102A63);
  /// Muted navy — unfilled progress track on a [primary] surface.
  static const Color onPrimaryTrack = Color(0xFF47608F);

  // ── Surfaces ────────────────────────────────────────────────────────────
  /// Pure white — scaffold background of every screen.
  static const Color background = Color(0xFFFFFFFF);
  /// Pale blue — cards, panels and round buttons on the white page.
  static const Color surface = Color(0xFFEEF2FA);

  // ── Borders & dividers ──────────────────────────────────────────────────
  static const Color border = Color(0xFFD5DDEE);
  static const Color borderLight = Color(0xFFD5DDEE);
  static const Color divider = Color(0xFFE4E9F4);

  // ── Text ────────────────────────────────────────────────────────────────
  /// Deep navy — section headers and labels (high contrast on white).
  static const Color textPrimary = Color(0xFF102A63);
  static const Color textSecondary = Color(0xFF4F618C);

  // ── Accents ─────────────────────────────────────────────────────────────
  /// Background of the first-launch settings-reminder banner.
  static const Color bannerBackground = Color(0xFFEEF2FA);
}
