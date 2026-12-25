import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// Name records of a TrueType font, by name id, in Windows Unicode.
Map<int, String> _names(ByteData font) {
  for (var i = 0; i < font.getUint16(4); i++) {
    final entry = 12 + i * 16;
    if (font.getUint32(entry) != 0x6E616D65) continue; // 'name'
    final table = font.getUint32(entry + 8);
    final strings = table + font.getUint16(table + 4);
    return {
      for (var r = table + 6;
          r < table + 6 + font.getUint16(table + 2) * 12;
          r += 12)
        if (font.getUint16(r) == 3 && font.getUint16(r + 2) == 1)
          font.getUint16(r + 6): String.fromCharCodes([
            for (var c = 0; c < font.getUint16(r + 8); c += 2)
              font.getUint16(strings + font.getUint16(r + 10) + c),
          ]),
    };
  }
  return const {};
}

void main() {
  // App Store validation, ITMS-90853 'name' table usability (Apple TN3214).
  final fonts = Directory('assets/fonts')
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.ttf'));

  for (final file in fonts) {
    test('${file.uri.pathSegments.last} has every name Apple requires', () {
      final names = _names(ByteData.sublistView(file.readAsBytesSync()));
      for (final (id, what) in [
        (1, 'family'),
        (2, 'style'),
        (4, 'full'),
        (6, 'PostScript'),
      ]) {
        expect(names[id], isNotEmpty, reason: '$what name');
      }
      expect(names[6], matches(RegExp(r'^[!-~]{1,63}$')));
    });
  }
}
