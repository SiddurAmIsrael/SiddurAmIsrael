import 'package:siddur_am_israel_chai/core/data/cities.dart';
import 'package:siddur_am_israel_chai/domain/repositories/i_settings_repository.dart';
import 'package:siddur_am_israel_chai/domain/services/city_clock.dart';

/// On the very first launch, asks for the first-run setup and fills in what the
/// device tells by itself: its [language], and a city that shares its clock.
/// Whoever already used the app keeps everything as it was.
void prepareFirstLaunch(
  ISettingsRepository settings, {
  required String language,
  required DateTime now,
}) {
  if (!settings.isFirstLaunch) return;
  settings
    ..setIsSetupDone(false)
    ..setAppLanguage(language)
    ..setLocationCityId(
      kCities
          .firstWhere(
            (city) => !city.differsFromPhone(now),
            orElse: () => kDefaultCity,
          )
          .id,
    );
}
