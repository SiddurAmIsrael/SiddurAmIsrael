import 'package:siddur_am_israel_chai/domain/entities/avot_season.dart';
import 'package:siddur_am_israel_chai/domain/entities/page_design.dart';
import 'package:siddur_am_israel_chai/domain/entities/havdalah_time.dart';
import 'package:siddur_am_israel_chai/domain/entities/reminder.dart';
import 'package:siddur_am_israel_chai/domain/entities/user_context.dart';

/// Persistent user preferences. Backed by SharedPreferences in production;
/// can be mocked in tests by providing an in-memory implementation.
abstract class ISettingsRepository {
  /// Whether the app has never saved anything on this device.
  bool get isFirstLaunch;

  /// False only from the first launch until the first-run setup is finished.
  bool getIsSetupDone();
  Future<void> setIsSetupDone(bool value);

  String getNusach();
  Future<void> setNusach(String value);

  Gender getGender();
  Future<void> setGender(Gender value);

  bool getIsInIsrael();
  Future<void> setIsInIsrael(bool value);

  bool getWithMinyan();
  Future<void> setWithMinyan(bool value);

  PurimDate getPurimDate();
  Future<void> setPurimDate(PurimDate value);

  double getFontSizeFactor();
  Future<void> setFontSizeFactor(double value);

  bool getHasSeenSettingsBanner();
  Future<void> setHasSeenSettingsBanner(bool value);

  bool getShowSegmentLabels();
  Future<void> setShowSegmentLabels(bool value);

  /// Whether the holy Names are written in full in the texts.
  bool getShowDivineNames();
  Future<void> setShowDivineNames(bool value);

  Set<String> getExpandedSegments();
  Future<void> setExpandedSegments(Set<String> ids);

  bool getWearsTallitGadol();
  Future<void> setWearsTallitGadol(bool value);

  /// Selected city id for zmanim (defaults to Jerusalem).
  String getLocationCityId();
  Future<void> setLocationCityId(String value);

  /// Location mode: 'city' (fixed) or 'gps' (default 'city').
  String getLocationMode();
  Future<void> setLocationMode(String value);

  /// Minutes from candle lighting to sunset; null (default) follows the place.
  int? getCandleLightingMinutes();
  Future<void> setCandleLightingMinutes(int? value);

  /// Until when Pirkei Avot is read; null (default) follows the nusach.
  AvotSeason? getAvotSeason();
  Future<void> setAvotSeason(AvotSeason? value);

  HavdalahTime getHavdalahTime();
  Future<void> setHavdalahTime(HavdalahTime value);

  /// Whether the sick are named in the blessing of healing (default false).
  bool getPrayForSick();
  Future<void> setPrayForSick(bool value);

  /// Whether the reader prays there for their own recovery (default false).
  bool getPrayForOwnRecovery();
  Future<void> setPrayForOwnRecovery(bool value);

  /// Appearance: 'light' (default), 'dark' or 'system'.
  String getThemeMode();
  Future<void> setThemeMode(String value);

  /// Name of the chosen colour set ('israel' by default).
  String getColorTheme();
  Future<void> setColorTheme(String value);

  /// Name of the font of the prayer text (empty until one is chosen).
  String getPrayerFont();
  Future<void> setPrayerFont(String value);

  /// How the prayers are set (regular by default).
  PageDesign getPageDesign();
  Future<void> setPageDesign(PageDesign value);

  /// Whether the screen stays on while the app is open (default true).
  bool getKeepScreenOn();
  Future<void> setKeepScreenOn(bool value);

  /// Whether the readers offer automatic scrolling (default false).
  bool getAutoScrollEnabled();
  Future<void> setAutoScrollEnabled(bool value);

  /// Speed level of the automatic scrolling, from 1 to 10 (default 3).
  int getAutoScrollSpeed();
  Future<void> setAutoScrollSpeed(int value);

  /// Which reminders to send, and how long ahead (all off by default).
  ReminderSettings getReminderSettings();
  Future<void> setReminderSettings(ReminderSettings value);

  /// Interface language code ('he' | 'en' | 'ru' | 'fr' | 'es'). Defaults to 'he'.
  /// Affects only the framework UI, never the prayer texts.
  String getAppLanguage();
  Future<void> setAppLanguage(String value);
}
