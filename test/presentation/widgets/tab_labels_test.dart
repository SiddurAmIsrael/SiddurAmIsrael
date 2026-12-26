import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_locale.dart';

import '../../support/app_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final language in AppLanguage.values) {
    for (final scale in const [1.0, 1.6]) {
      testWidgets('tab labels stay on one line: ${language.code}, $scale',
          (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpApp(tester,
            now: DateTime(2026, 12, 24, 13),
            size: const Size(320, 640),
            settings: {'v1.settings.app_language': language.code});
        await shot(tester, 'tabs_${language.code}_$scale');
        final labels = find.descendant(
            of: find.byType(NavigationBar), matching: find.byType(RichText));
        var checked = 0;
        for (final element in labels.evaluate()) {
          final paragraph = element.renderObject! as RenderParagraph;
          final text = paragraph.text.toPlainText();
          if (!RegExp(r'\p{L}{2}', unicode: true).hasMatch(text)) continue;
          final lines = {
            for (final box in paragraph.getBoxesForSelection(
                TextSelection(baseOffset: 0, extentOffset: text.length)))
              box.top.round()
          };
          expect(lines, hasLength(1), reason: text);
          checked++;
        }
        expect(checked, greaterThanOrEqualTo(5));
      });
    }
  }
}
