import 'package:siddur_am_israel_chai/data/datasources/local/settings_local_datasource.dart';
import 'package:siddur_am_israel_chai/domain/entities/city.dart';
import 'package:siddur_am_israel_chai/domain/entities/avot_season.dart';
import 'package:siddur_am_israel_chai/domain/entities/page_design.dart';
import 'package:siddur_am_israel_chai/domain/entities/havdalah_time.dart';
import 'package:siddur_am_israel_chai/domain/entities/reminder.dart';
import 'package:siddur_am_israel_chai/domain/entities/user_context.dart';
import 'package:siddur_am_israel_chai/domain/repositories/i_settings_repository.dart';

class SettingsRepositoryImpl implements ISettingsRepository {
  SettingsRepositoryImpl(this._ds);

  final SettingsLocalDatasource _ds;

  static const _defaultNusach = 'edot_mizrach';
  static const _defaultGender = Gender.male;
  static const _defaultIsInIsrael = true;
  static const _defaultWithMinyan = true;
  static const _defaultPurimDate = PurimDate.fourteenth;
  static const _defaultFontSize = 1.0;

  @override
  bool get isFirstLaunch => _ds.isEmpty;

  @override
  bool getIsSetupDone() => _ds.readSetupDone() ?? true;

  @override
  Future<void> setIsSetupDone(bool value) => _ds.writeSetupDone(value);

  @override
  String getNusach() => _ds.readNusach() ?? _defaultNusach;

  @override
  Future<void> setNusach(String value) => _ds.writeNusach(value);

  @override
  Gender getGender() {
    final raw = _ds.readGender();
    return Gender.values.firstWhere(
      (g) => g.name == raw,
      orElse: () => _defaultGender,
    );
  }

  @override
  Future<void> setGender(Gender value) => _ds.writeGender(value.name);

  @override
  bool getIsInIsrael() => _ds.readIsInIsrael() ?? _defaultIsInIsrael;

  @override
  Future<void> setIsInIsrael(bool value) => _ds.writeIsInIsrael(value);

  @override
  bool getWithMinyan() => _ds.readWithMinyan() ?? _defaultWithMinyan;

  @override
  Future<void> setWithMinyan(bool value) => _ds.writeWithMinyan(value);

  @override
  PurimDate getPurimDate() {
    final raw = _ds.readPurimDate();
    return PurimDate.values.firstWhere(
      (p) => p.name == raw,
      orElse: () => _defaultPurimDate,
    );
  }

  @override
  Future<void> setPurimDate(PurimDate value) => _ds.writePurimDate(value.name);

  @override
  double getFontSizeFactor() {
    final v = _ds.readFontSize() ?? _defaultFontSize;
    return v.clamp(0.6, 1.6);
  }

  @override
  Future<void> setFontSizeFactor(double value) =>
      _ds.writeFontSize(value.clamp(0.6, 1.6));

  @override
  bool getHasSeenSettingsBanner() => _ds.readSeenBanner() ?? false;

  @override
  Future<void> setHasSeenSettingsBanner(bool value) =>
      _ds.writeSeenBanner(value);

  @override
  bool getShowSegmentLabels() => _ds.readShowLabels() ?? true;

  @override
  Future<void> setShowSegmentLabels(bool value) => _ds.writeShowLabels(value);

  @override
  bool getShowDivineNames() => _ds.readShowDivineNames() ?? true;

  @override
  Future<void> setShowDivineNames(bool value) =>
      _ds.writeShowDivineNames(value);

  @override
  Set<String> getExpandedSegments() => _ds.readExpandedSegments();

  @override
  Future<void> setExpandedSegments(Set<String> ids) =>
      _ds.writeExpandedSegments(ids);

  @override
  bool getWearsTallitGadol() => _ds.readWearsTallitGadol();

  @override
  Future<void> setWearsTallitGadol(bool value) =>
      _ds.writeWearsTallitGadol(value);

  static const _defaultLocationCity = 'jerusalem';

  @override
  String getLocationCityId() => _ds.readLocationCity() ?? _defaultLocationCity;

  @override
  Future<void> setLocationCityId(String value) => _ds.writeLocationCity(value);

  @override
  String getLocationMode() => _ds.readLocationMode() ?? 'city';

  @override
  Future<void> setLocationMode(String value) => _ds.writeLocationMode(value);

  @override
  int? getCandleLightingMinutes() {
    final minutes = _ds.readCandleLighting();
    return City.candleLightingChoices.contains(minutes) ? minutes : null;
  }

  @override
  Future<void> setCandleLightingMinutes(int? value) =>
      _ds.writeCandleLighting(value);

  @override
  AvotSeason? getAvotSeason() =>
      AvotSeason.values.asNameMap()[_ds.readAvotSeason()];

  @override
  Future<void> setAvotSeason(AvotSeason? value) =>
      _ds.writeAvotSeason(value?.name);

  @override
  HavdalahTime getHavdalahTime() =>
      HavdalahTime.values.asNameMap()[_ds.readHavdalah()] ??
      HavdalahTime.degrees8Point5;

  @override
  Future<void> setHavdalahTime(HavdalahTime value) =>
      _ds.writeHavdalah(value.name);

  @override
  bool getPrayForSick() => _ds.readPrayForSick() ?? false;

  @override
  Future<void> setPrayForSick(bool value) => _ds.writePrayForSick(value);

  @override
  bool getPrayForOwnRecovery() => _ds.readPrayForOwnRecovery() ?? false;

  @override
  Future<void> setPrayForOwnRecovery(bool value) =>
      _ds.writePrayForOwnRecovery(value);

  static const _themeModes = {'light', 'dark', 'system'};

  @override
  String getThemeMode() {
    final raw = _ds.readThemeMode();
    return _themeModes.contains(raw) ? raw! : 'light';
  }

  @override
  Future<void> setThemeMode(String value) => _ds.writeThemeMode(value);

  @override
  String getColorTheme() => _ds.readColorTheme() ?? 'israel';

  @override
  Future<void> setColorTheme(String value) => _ds.writeColorTheme(value);

  @override
  String getPrayerFont() => _ds.readPrayerFont() ?? '';

  @override
  Future<void> setPrayerFont(String value) => _ds.writePrayerFont(value);

  @override
  PageDesign getPageDesign() =>
      PageDesign.values.asNameMap()[_ds.readPageDesign()] ?? PageDesign.regular;

  @override
  Future<void> setPageDesign(PageDesign value) =>
      _ds.writePageDesign(value.name);

  @override
  bool getKeepScreenOn() => _ds.readKeepScreenOn() ?? true;

  @override
  Future<void> setKeepScreenOn(bool value) => _ds.writeKeepScreenOn(value);

  @override
  bool getAutoScrollEnabled() => _ds.readAutoScrollEnabled() ?? false;

  @override
  Future<void> setAutoScrollEnabled(bool value) =>
      _ds.writeAutoScrollEnabled(value);

  static const _defaultAutoScrollSpeed = 3;

  @override
  int getAutoScrollSpeed() =>
      (_ds.readAutoScrollSpeed() ?? _defaultAutoScrollSpeed).clamp(1, 10);

  @override
  Future<void> setAutoScrollSpeed(int value) =>
      _ds.writeAutoScrollSpeed(value.clamp(1, 10));

  @override
  ReminderSettings getReminderSettings() {
    final names = _ds.readReminders() ?? const [];
    final lead = _ds.readReminderLead();
    return ReminderSettings(
      enabled: {
        for (final kind in ReminderKind.values)
          if (names.contains(kind.name)) kind,
      },
      leadMinutes: ReminderSettings.leadChoices.contains(lead)
          ? lead!
          : ReminderSettings.defaultLead,
    );
  }

  @override
  Future<void> setReminderSettings(ReminderSettings value) async {
    await _ds.writeReminders([for (final kind in value.enabled) kind.name]);
    await _ds.writeReminderLead(value.leadMinutes);
  }

  static const _defaultAppLanguage = 'he';
  static const _supportedLanguages = {'he', 'en', 'ru', 'fr', 'es'};

  @override
  String getAppLanguage() {
    final raw = _ds.readAppLanguage();
    return (raw != null && _supportedLanguages.contains(raw))
        ? raw
        : _defaultAppLanguage;
  }

  @override
  Future<void> setAppLanguage(String value) => _ds.writeAppLanguage(
        _supportedLanguages.contains(value) ? value : _defaultAppLanguage,
      );
}
