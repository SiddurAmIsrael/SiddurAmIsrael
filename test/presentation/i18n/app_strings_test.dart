import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:siddur_am_israel_chai/data/datasources/local/settings_local_datasource.dart';
import 'package:siddur_am_israel_chai/data/repositories/settings_repository_impl.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_locale.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';

Set<String> _placeholders(String text) =>
    {for (final m in RegExp(r'\{\w+\}').allMatches(text)) m[0]!};

void main() {
  test('every string is translated to every language, with its placeholders',
      () {
    for (final MapEntry(key: id, value: texts) in AppStrings.table.entries) {
      for (final language in AppLanguage.values) {
        final text = texts[language.code];
        expect(text, isNotNull, reason: '$id in ${language.code}');
        expect(text!.trim(), isNotEmpty, reason: '$id in ${language.code}');
        expect(_placeholders(text), _placeholders(texts['he']!),
            reason: '$id in ${language.code}');
      }
    }
  });

  test('every language can be saved and read back', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsRepositoryImpl(
        SettingsLocalDatasource(await SharedPreferences.getInstance()));
    for (final language in AppLanguage.values) {
      await settings.setAppLanguage(language.code);
      expect(AppLanguage.fromCode(settings.getAppLanguage()), language);
    }
  });
}
