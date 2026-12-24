import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siddur_am_israel_chai/core/data/cities.dart';
import 'package:siddur_am_israel_chai/core/utils/geo_bearing.dart';
import 'package:siddur_am_israel_chai/presentation/pages/compass/compass_screen.dart';
import 'package:siddur_am_israel_chai/presentation/providers/compass_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_theme.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/direction_ring.dart';

void main() {
  final city = kCities.firstWhere((c) => c.id == 'tel_aviv');
  final bearing = bearingToHarHabayit(city.latitude, city.longitude);

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final loader = FontLoader('Assistant');
    for (final w in ['Regular', 'SemiBold', 'Bold', 'ExtraBold']) {
      loader.addFont(rootBundle.load('assets/fonts/Assistant-$w.ttf'));
    }
    await loader.load();
  });

  Future<StreamController<double?>> pump(
    WidgetTester tester, {
    Size size = const Size(390, 760),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final readings = StreamController<double?>();
    addTearDown(readings.close);
    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          compassLocationProvider.overrideWith((ref) async => city),
          headingProvider.overrideWith((ref) => readings.stream),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          home: const CompassScreen(),
        ),
      ),
    ));
    return readings;
  }

  Future<void> turnTo(
    WidgetTester tester,
    StreamController<double?> readings,
    double heading, {
    void Function()? eachFrame,
  }) async {
    readings.add(heading);
    await tester.pump();
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      eachFrame?.call();
    }
  }

  Future<void> shot(WidgetTester tester, String name) async {
    final dir = Platform.environment['DESIGN_SHOTS'];
    if (dir == null) return;
    final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('shot')));
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$dir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  testWidgets('says how far and to which side to turn', (tester) async {
    final readings = await pump(tester);
    await turnTo(tester, readings, bearing - 52);
    expect(find.text('52°'), findsOneWidget);
    expect(find.text('ימינה'), findsOneWidget);
    await shot(tester, 'compass_turn');

    await turnTo(tester, readings, bearing + 30);
    expect(find.text('30°'), findsOneWidget);
    expect(find.text('שמאלה'), findsOneWidget);
  });

  testWidgets('nothing moves when the ring closes', (tester) async {
    final readings = await pump(tester, size: const Size(320, 560));
    await turnTo(tester, readings, bearing - 60);
    final ring = find.byType(DirectionRing);
    final before = tester.getRect(ring);

    await turnTo(tester, readings, bearing,
        eachFrame: () => expect(tester.getRect(ring), before));
    expect(find.text('מול הר הבית'), findsOneWidget);
    await shot(tester, 'compass_facing');
  });

  testWidgets('fits a small phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final readings = await pump(tester, size: const Size(320, 560));
    await turnTo(tester, readings, bearing - 120);
    expect(tester.takeException(), isNull);
    await shot(tester, 'compass_small');
  });
}
