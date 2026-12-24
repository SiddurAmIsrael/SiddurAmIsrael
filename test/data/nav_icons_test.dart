import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every menu icon is centred over its label', () {
    final font =
        ByteData.sublistView(File('assets/fonts/NavIcons.ttf').readAsBytesSync());
    final tables = <String, int>{
      for (var i = 0; i < font.getUint16(4); i++)
        String.fromCharCodes(
                [for (var c = 0; c < 4; c++) font.getUint8(12 + i * 16 + c)]):
            font.getUint32(12 + i * 16 + 8),
    };
    final glyphs = font.getUint16(tables['maxp']! + 4);
    final metrics = font.getUint16(tables['hhea']! + 34);
    final longLoca = font.getInt16(tables['head']! + 50) == 1;
    int offset(int i) => longLoca
        ? font.getUint32(tables['loca']! + i * 4)
        : font.getUint16(tables['loca']! + i * 2) * 2;

    var icons = 0;
    for (var i = 1; i < glyphs; i++) {
      if (offset(i) == offset(i + 1)) continue;
      final glyph = tables['glyf']! + offset(i);
      final xMin = font.getInt16(glyph + 2);
      final xMax = font.getInt16(glyph + 6);
      // Glyphs after the last full metric share its width.
      final full = i < metrics;
      final width =
          font.getUint16(tables['hmtx']! + (full ? i : metrics - 1) * 4);
      final bearing = font.getInt16(tables['hmtx']! +
          (full ? i * 4 + 2 : metrics * 4 + (i - metrics) * 2));
      // Text engines draw the glyph at its bearing, not at its own xMin.
      final right = width - bearing - (xMax - xMin);
      expect((bearing - right).abs(), lessThanOrEqualTo(2), reason: 'glyph $i');
      icons++;
    }
    expect(icons, 5);
  });
}
