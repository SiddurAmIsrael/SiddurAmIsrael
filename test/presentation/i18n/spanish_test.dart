import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('every tab fits a small phone in Spanish', (tester) async {
    await pumpApp(tester,
        now: DateTime(2026, 12, 24, 13),
        size: const Size(320, 640),
        settings: {'v1.settings.app_language': 'es'});
    for (final (i, name) in const [
      'Rezos',
      'Berajot',
      'Tehilim',
      'Calendario',
      'Ajustes',
    ].indexed) {
      await tester.tap(tab(name));
      await settle(tester);
      await shot(tester, 'es_$i');
      expect(tester.takeException(), isNull, reason: name);
    }
    for (var i = 5; i < 9; i++) {
      await tester.drag(
          find.byType(ListView).hitTestable(), const Offset(0, -450));
      await settle(tester);
      await shot(tester, 'es_$i');
      expect(tester.takeException(), isNull, reason: 'Ajustes');
    }
  });
}
