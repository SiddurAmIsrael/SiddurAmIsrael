import 'package:shared_preferences/shared_preferences.dart';

/// Thin typed wrapper over [SharedPreferences]. All keys are versioned
/// (`v1.*`) so future schema changes can migrate without trampling.
class SettingsLocalDatasource {
  SettingsLocalDatasource(this._prefs);

  final SharedPreferences _prefs;

  static const _kNusach = 'v1.settings.nusach';
  static const _kGender = 'v1.settings.gender';
  static const _kIsInIsrael = 'v1.settings.is_in_israel';
  static const _kWithMinyan = 'v1.settings.with_minyan';
  static const _kPurimDate = 'v1.settings.purim_date';
  static const _kFontSize = 'v1.settings.font_size_factor';
  static const _kSeenBanner = 'v1.settings.seen_banner';
  static const _kShowLabels = 'v1.settings.show_labels';
  static const _kShowDivineNames = 'v1.settings.show_divine_names';
  static const _kExpandedSegments = 'v1.settings.expanded_segments';
  static const _kWearsTallitGadol = 'v1.settings.wears_tallit_gadol';

  /// Whether no part of the app has saved anything yet.
  bool get isEmpty => !_prefs.getKeys().any((key) => key.startsWith('v1.'));

  static const _kSetupDone = 'v1.settings.setup_done';
  bool? readSetupDone() => _prefs.getBool(_kSetupDone);
  Future<void> writeSetupDone(bool v) => _prefs.setBool(_kSetupDone, v);

  String? readNusach() => _prefs.getString(_kNusach);
  Future<void> writeNusach(String v) => _prefs.setString(_kNusach, v);

  String? readGender() => _prefs.getString(_kGender);
  Future<void> writeGender(String v) => _prefs.setString(_kGender, v);

  bool? readIsInIsrael() => _prefs.getBool(_kIsInIsrael);
  Future<void> writeIsInIsrael(bool v) => _prefs.setBool(_kIsInIsrael, v);

  bool? readWithMinyan() => _prefs.getBool(_kWithMinyan);
  Future<void> writeWithMinyan(bool v) => _prefs.setBool(_kWithMinyan, v);

  String? readPurimDate() => _prefs.getString(_kPurimDate);
  Future<void> writePurimDate(String v) => _prefs.setString(_kPurimDate, v);

  double? readFontSize() => _prefs.getDouble(_kFontSize);
  Future<void> writeFontSize(double v) => _prefs.setDouble(_kFontSize, v);

  bool? readSeenBanner() => _prefs.getBool(_kSeenBanner);
  Future<void> writeSeenBanner(bool v) => _prefs.setBool(_kSeenBanner, v);

  bool? readShowLabels() => _prefs.getBool(_kShowLabels);
  Future<void> writeShowLabels(bool v) => _prefs.setBool(_kShowLabels, v);

  bool? readShowDivineNames() => _prefs.getBool(_kShowDivineNames);
  Future<void> writeShowDivineNames(bool v) =>
      _prefs.setBool(_kShowDivineNames, v);

  /// Returns the set of optional segment IDs the user has chosen to keep open.
  Set<String> readExpandedSegments() {
    final raw = _prefs.getString(_kExpandedSegments) ?? '';
    if (raw.isEmpty) return {};
    return raw.split(',').where((s) => s.isNotEmpty).toSet();
  }

  Future<void> writeExpandedSegments(Set<String> ids) =>
      _prefs.setString(_kExpandedSegments, ids.join(','));

  bool readWearsTallitGadol() => _prefs.getBool(_kWearsTallitGadol) ?? true;
  Future<void> writeWearsTallitGadol(bool v) =>
      _prefs.setBool(_kWearsTallitGadol, v);

  // Selected city id for zmanim (see lib/core/data/cities.dart). Default handled
  // in the repository.
  static const _kLocationCity = 'v1.settings.location_city';
  String? readLocationCity() => _prefs.getString(_kLocationCity);
  Future<void> writeLocationCity(String v) =>
      _prefs.setString(_kLocationCity, v);

  // Location mode: 'city' (fixed) or 'gps'. Default handled in the repository.
  static const _kLocationMode = 'v1.settings.location_mode';
  String? readLocationMode() => _prefs.getString(_kLocationMode);
  Future<void> writeLocationMode(String v) =>
      _prefs.setString(_kLocationMode, v);

  static const _kCandleLighting = 'v1.settings.candle_lighting';
  int? readCandleLighting() => _prefs.getInt(_kCandleLighting);
  Future<void> writeCandleLighting(int? v) => v == null
      ? _prefs.remove(_kCandleLighting)
      : _prefs.setInt(_kCandleLighting, v);

  static const _kAvotSeason = 'v1.settings.avot_season';
  String? readAvotSeason() => _prefs.getString(_kAvotSeason);
  Future<void> writeAvotSeason(String? v) => v == null
      ? _prefs.remove(_kAvotSeason)
      : _prefs.setString(_kAvotSeason, v);

  static const _kHavdalah = 'v1.settings.havdalah';
  String? readHavdalah() => _prefs.getString(_kHavdalah);
  Future<void> writeHavdalah(String v) => _prefs.setString(_kHavdalah, v);

  static const _kPrayForSick = 'v1.settings.pray_for_sick';
  bool? readPrayForSick() => _prefs.getBool(_kPrayForSick);
  Future<void> writePrayForSick(bool v) => _prefs.setBool(_kPrayForSick, v);

  static const _kOwnRecovery = 'v1.settings.pray_for_own_recovery';
  bool? readPrayForOwnRecovery() => _prefs.getBool(_kOwnRecovery);
  Future<void> writePrayForOwnRecovery(bool v) =>
      _prefs.setBool(_kOwnRecovery, v);

  /// Appearance: 'light', 'dark' or 'system'.
  static const _kThemeMode = 'v1.settings.theme_mode';
  String? readThemeMode() => _prefs.getString(_kThemeMode);
  Future<void> writeThemeMode(String v) => _prefs.setString(_kThemeMode, v);

  static const _kColorTheme = 'v1.settings.color_theme';
  String? readColorTheme() => _prefs.getString(_kColorTheme);
  Future<void> writeColorTheme(String v) => _prefs.setString(_kColorTheme, v);

  static const _kPrayerFont = 'v1.settings.prayer_font';
  String? readPrayerFont() => _prefs.getString(_kPrayerFont);
  Future<void> writePrayerFont(String v) => _prefs.setString(_kPrayerFont, v);

  static const _kPageDesign = 'v1.settings.page_design';
  String? readPageDesign() => _prefs.getString(_kPageDesign);
  Future<void> writePageDesign(String v) => _prefs.setString(_kPageDesign, v);

  static const _kKeepScreenOn = 'v1.settings.keep_screen_on';
  bool? readKeepScreenOn() => _prefs.getBool(_kKeepScreenOn);
  Future<void> writeKeepScreenOn(bool v) => _prefs.setBool(_kKeepScreenOn, v);

  static const _kAutoScroll = 'v1.settings.auto_scroll';
  bool? readAutoScrollEnabled() => _prefs.getBool(_kAutoScroll);
  Future<void> writeAutoScrollEnabled(bool v) =>
      _prefs.setBool(_kAutoScroll, v);

  static const _kAutoScrollSpeed = 'v1.settings.auto_scroll_speed';
  int? readAutoScrollSpeed() => _prefs.getInt(_kAutoScrollSpeed);
  Future<void> writeAutoScrollSpeed(int v) =>
      _prefs.setInt(_kAutoScrollSpeed, v);

  static const _kReminders = 'v1.settings.reminders';
  List<String>? readReminders() => _prefs.getStringList(_kReminders);
  Future<void> writeReminders(List<String> v) =>
      _prefs.setStringList(_kReminders, v);

  static const _kReminderLead = 'v1.settings.reminder_lead';
  int? readReminderLead() => _prefs.getInt(_kReminderLead);
  Future<void> writeReminderLead(int v) => _prefs.setInt(_kReminderLead, v);

  /// Interface language code (e.g. 'he', 'en', 'ru', 'fr', 'es'). Affects only the
  /// app's framework UI (tabs, titles, settings) — never the prayer texts.
  static const _kAppLanguage = 'v1.settings.app_language';
  String? readAppLanguage() => _prefs.getString(_kAppLanguage);
  Future<void> writeAppLanguage(String v) =>
      _prefs.setString(_kAppLanguage, v);
}
