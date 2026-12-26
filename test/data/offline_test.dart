import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The siddur works without a network and never opens a connection.
void main() {
  test('no dependency that goes online', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final package in [
      'google_fonts',
      'http',
      'dio',
      'web_socket_channel',
      'firebase_core',
      'webview_flutter',
      'cached_network_image',
    ]) {
      expect(
        pubspec,
        isNot(matches(RegExp('^  $package:', multiLine: true))),
        reason: package,
      );
    }
  });

  test('no networking in the code', () {
    final online = RegExp(
      r"HttpClient|Socket\b|NetworkImage|Image\.network|https?://",
    );
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final file in files) {
      final code = file
          .readAsLinesSync()
          .where((line) => !line.trimLeft().startsWith('//'))
          .join('\n');
      expect(online.firstMatch(code)?.group(0), isNull, reason: file.path);
    }
  });

  test('the Android release does not ask for the internet', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml');
    expect(manifest.readAsStringSync(), isNot(contains('INTERNET')));
  });
}
