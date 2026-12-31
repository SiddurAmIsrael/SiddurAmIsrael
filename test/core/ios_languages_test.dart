import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_locale.dart';

/// The App Store lists the languages of the app by its `.lproj` folders. A
/// language of the interface without one is missing from the store page.
void main() {
  final script = File('ci/configure_ios.rb').readAsStringSync();
  final registered = RegExp(
    r'LANGUAGES = %w\[([^\]]*)\]',
  ).firstMatch(script)!.group(1)!.split(' ');
  final plist = File('ios/Runner/Info.plist').readAsStringSync();

  for (final locale in AppLanguage.supportedLocales) {
    final code = locale.languageCode;
    test('iOS declares the interface language "$code"', () {
      final strings = File('ios/Runner/$code.lproj/InfoPlist.strings');
      expect(strings.existsSync(), isTrue);
      expect(strings.readAsStringSync(), contains('"CFBundleDisplayName" = "'));
      expect(registered, contains(code));
      expect(plist, contains('<string>$code</string>'));
    });
  }
}
