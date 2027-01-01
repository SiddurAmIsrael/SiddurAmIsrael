import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siddur_am_israel_chai/domain/entities/reminder.dart';
import 'package:siddur_am_israel_chai/domain/entities/widget_content.dart';
import 'package:siddur_am_israel_chai/domain/services/i_notification_scheduler.dart';
import 'package:siddur_am_israel_chai/domain/services/i_screen_awake.dart';
import 'package:siddur_am_israel_chai/domain/services/i_store_rating.dart';
import 'package:siddur_am_israel_chai/domain/services/i_zmanim_widget.dart';
import 'package:siddur_am_israel_chai/presentation/app.dart';
import 'package:siddur_am_israel_chai/presentation/providers/device_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/prayer_font.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/menu_tile.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/side_menu.dart';

/// Set DESIGN_SHOTS to a directory to save a PNG of each screen.
final String? _shotsDir = Platform.environment['DESIGN_SHOTS'];

Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    loader.addFont(rootBundle.load(f));
  }
  await loader.load();
}

/// Records whether the app asked for the screen to stay on.
class FakeScreenAwake implements IScreenAwake {
  bool isOn = false;

  @override
  Future<void> keepOn(bool isOn) async => this.isOn = isOn;
}

final screenAwake = FakeScreenAwake();

/// Keeps what the app scheduled instead of showing it.
class FakeNotifications implements INotificationScheduler {
  bool isAllowed = true;
  List<Notice> notices = const [];

  @override
  Future<bool> requestPermission() async => isAllowed;

  @override
  Future<void> replaceAll(List<Notice> notices) async => this.notices = notices;
}

/// A fresh one for each [pumpApp].
var notifications = FakeNotifications();

class FakeZmanimWidget implements IZmanimWidget {
  WidgetContent? content;

  /// Put a target in to tap a widget.
  final tapped = StreamController<WidgetTarget>.broadcast();

  @override
  Future<void> update(WidgetContent content) async => this.content = content;

  @override
  Stream<WidgetTarget> get taps => tapped.stream;
}

final homeWidget = FakeZmanimWidget();

class FakeStoreRating implements IStoreRating {
  int asked = 0;
  int opened = 0;

  @override
  bool get isOffered => true;

  @override
  Future<void> ask() async => asked++;

  @override
  Future<void> openStorePage() async => opened++;
}

/// A new one for every [pumpApp].
var storeRating = FakeStoreRating();

/// Loads the bundled fonts. Call from `setUpAll`.
/// [uiFontsDir] replaces the interface font with the files of a folder.
Future<void> loadAppFonts({String? uiFontsDir}) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final assistant = [
    for (final w in ['Regular', 'SemiBold', 'Bold', 'ExtraBold'])
      'Assistant-$w.ttf',
  ];
  if (uiFontsDir == null) {
    await _loadFont('Assistant', [for (final f in assistant) 'assets/fonts/$f']);
  } else {
    final loader = FontLoader('Assistant');
    for (final f in assistant) {
      final bytes = File('$uiFontsDir/$f').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
  for (final font in PrayerFont.values) {
    await _loadFont(font.family, [
      for (final w in ['Regular', 'Bold']) 'assets/fonts/${font.family}-$w.ttf',
    ]);
  }
  await _loadFont('NavIcons', ['assets/fonts/NavIcons.ttf']);
  await _loadFont('MaterialIcons', ['fonts/MaterialIcons-Regular.otf']);
}

/// Waits for the prayer content to load.
Future<void> settle(WidgetTester tester) async {
  // Prayer content is read from real assets, so let real async work finish.
  for (var i = 0; i < 60; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final loading = find.byType(CircularProgressIndicator).evaluate();
    if (i >= 5 && loading.isEmpty) return;
  }
  fail('The screen never finished loading.');
}

/// Saves the screen as [name] when DESIGN_SHOTS is set.
Future<void> shot(WidgetTester tester, String name) async {
  final dir = _shotsDir;
  if (dir == null) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('shot')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$dir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

/// Runs the whole app at [now].
Future<void> pumpApp(
  WidgetTester tester, {
  required DateTime now,
  Size size = const Size(390, 844),
  Map<String, Object> settings = const {},
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // Cached asset futures belong to the previous test's zone and never finish.
  rootBundle.clear();
  notifications = FakeNotifications();
  storeRating = FakeStoreRating();
  SharedPreferences.setMockInitialValues(settings);
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    RepaintBoundary(
      key: const ValueKey('shot'),
      child: ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          screenAwakeProvider.overrideWithValue(screenAwake),
          notificationSchedulerProvider.overrideWithValue(notifications),
          zmanimWidgetProvider.overrideWithValue(homeWidget),
          storeRatingProvider.overrideWithValue(storeRating),
          devDateTimeOverrideProvider.overrideWith((ref) => now),
          ...overrides,
        ],
        child: const SmartSiddurApp(),
      ),
    ),
  );
  await settle(tester);
}

/// The menu item called [label], in the bottom bar or in an iPad's side menu.
Finder tab(String label) => find.descendant(
  of: find.byWidgetPredicate(
    (w) => w is NavigationBar || w is SideMenu,
  ),
  matching: find.text(label),
);

/// Opens the settings, or one [part] of them.
Future<void> openSettings(WidgetTester tester, [String? part]) async {
  await tester.tap(tab('הגדרות'));
  await settle(tester);
  if (part == null) return;
  final row = find.widgetWithText(ListTile, part);
  await tester.scrollUntilVisible(row, 100,
      scrollable: find.byType(Scrollable).hitTestable().first);
  await tester.ensureVisible(row);
  await settle(tester);
  await tester.tap(row);
  await settle(tester);
}

/// Scrolls the menu on screen until [target] is built and visible.
Future<void> scrollTo(WidgetTester tester, Finder target) async {
  final list = find
      .ancestor(
        of: find.byType(MenuTile).first,
        matching: find.byType(Scrollable),
      )
      .evaluate()
      .first;
  await tester.scrollUntilVisible(
    target,
    120,
    scrollable: find.byElementPredicate((e) => e == list),
  );
  await tester.ensureVisible(target);
  await settle(tester);
}
