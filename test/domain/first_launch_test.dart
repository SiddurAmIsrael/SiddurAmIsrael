import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siddur_am_israel_chai/core/data/cities.dart';
import 'package:siddur_am_israel_chai/data/datasources/local/settings_local_datasource.dart';
import 'package:siddur_am_israel_chai/data/repositories/settings_repository_impl.dart';
import 'package:siddur_am_israel_chai/domain/services/city_clock.dart';
import 'package:siddur_am_israel_chai/domain/services/first_launch.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_locale.dart';

Future<SettingsRepositoryImpl> _settings(Map<String, Object> saved) async {
  SharedPreferences.setMockInitialValues(saved);
  return SettingsRepositoryImpl(
    SettingsLocalDatasource(await SharedPreferences.getInstance()),
  );
}

void main() {
  final now = DateTime(2027, 1, 3, 12);

  test('a new installation starts with the setup, in its language', () async {
    final settings = await _settings({});
    prepareFirstLaunch(settings, language: 'fr', now: now);

    expect(settings.getIsSetupDone(), isFalse);
    expect(settings.getAppLanguage(), 'fr');
    final city = cityById(settings.getLocationCityId());
    final isKnown = kCities.any((c) => !c.differsFromPhone(now));
    expect(city.differsFromPhone(now), !isKnown);
  });

  test('a setup that was interrupted keeps its answers', () async {
    final settings = await _settings({});
    prepareFirstLaunch(settings, language: 'fr', now: now);
    await settings.setAppLanguage('es');
    await settings.setNusach('sfard');
    prepareFirstLaunch(settings, language: 'fr', now: now);

    expect(settings.getIsSetupDone(), isFalse);
    expect(settings.getAppLanguage(), 'es');
    expect(settings.getNusach(), 'sfard');
  });

  // Version 2.2.0 saves the history of use at every launch.
  for (final saved in <Map<String, Object>>[
    {'v1.rating.history': '{}'},
    {'v1.settings.nusach': 'chabad'},
    {'v1.reading.tehillim_progress': '{"read":[1],"completed":0}'},
  ]) {
    test('an update changes nothing: ${saved.keys.single}', () async {
      final settings = await _settings(saved);
      prepareFirstLaunch(settings, language: 'en', now: now);

      expect(settings.getIsSetupDone(), isTrue);
      expect(settings.getAppLanguage(), 'he');
      expect(settings.getLocationCityId(), 'jerusalem');
    });
  }

  test('the first language of the device that the app speaks', () {
    AppLanguage of(List<Locale> locales) => AppLanguage.ofDevice(locales);
    expect(of(const [Locale('he', 'IL')]), AppLanguage.hebrew);
    expect(of(const [Locale('es', 'MX')]), AppLanguage.spanish);
    expect(
      of(const [Locale('de'), Locale('ru', 'RU'), Locale('en')]),
      AppLanguage.russian,
    );
    expect(of(const [Locale('de')]), AppLanguage.english);
    expect(of(const []), AppLanguage.english);
  });
}
