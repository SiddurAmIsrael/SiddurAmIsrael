

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siddur_am_israel_chai/presentation/app.dart';
import 'package:siddur_am_israel_chai/presentation/providers/device_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_theme.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/dev_overlay.dart';

import 'support/app_harness.dart';

/// Renders the App Store screenshots (1320×2868). They are written only when
/// STORE_SHOTS names a folder:
/// `STORE_SHOTS=build/store flutter test test/store_screenshots_test.dart`
final String? _dir = Platform.environment['STORE_SHOTS'];

const _canvas = Size(440, 956);
const _phone = Size(402, 800);

typedef _Shot = ({
  String name,
  String he,
  String en,
  DateTime now,
  Map<String, Object> settings,
  Future<void> Function(WidgetTester tester, bool isHebrew) open,
});

void main() {
  setUpAll(loadAppFonts);

  final thursday = DateTime(2026, 12, 24, 13, 20);
  final roshChodesh = DateTime(2027, 2, 8, 9);

  Future<void> openTab(WidgetTester tester, int index) async {
    await tester.tap(find.byType(NavigationDestination).at(index));
    await settle(tester);
  }

  final shots = <_Shot>[
    (
      name: '1_day',
      he: 'התפילה הנכונה\nבזמן הנכון',
      en: 'The right prayer\nat the right time',
      now: thursday,
      settings: {},
      open: (tester, _) => openTab(tester, 0),
    ),
    (
      name: '2_today',
      he: 'מה מיוחד היום?\nכתוב בראש התפילה',
      en: 'What is special today,\nat the top of the prayer',
      now: roshChodesh,
      settings: {},
      open: (_, _) async {},
    ),
    (
      name: '3_tehillim',
      he: 'כל ספר תהילים\nעם מעקב עד הסיום',
      en: 'All of Tehillim,\ntracked until you finish',
      now: thursday,
      settings: {
        'v1.reading.tehillim_progress':
            '{"read":[1,2,3,4,5,6,7,8,9],"completed":1}',
      },
      open: (tester, _) => openTab(tester, 2),
    ),
    (
      name: '4_blessings',
      he: 'ברכות, קידוש\nוהבדלה',
      en: 'Blessings, Kiddush\nand Havdalah',
      now: thursday,
      settings: {},
      open: (tester, _) => openTab(tester, 1),
    ),
    (
      name: '5_reminders',
      he: 'תזכורות לזמני היום\nלא בשבת ובחג',
      en: 'Reminders,\nnever on Shabbat',
      now: thursday,
      settings: {
        'v1.settings.reminders': [
          'sofZmanShma',
          'candleLighting',
          'kiddushLevana',
        ],
      },
      open: (tester, isHebrew) async {
        await openTab(tester, 4);
        final tile = find
            .widgetWithText(ListTile, isHebrew ? 'תזכורות' : 'Reminders');
        await tester.dragUntilVisible(
            tile, find.byType(ListView).hitTestable(), const Offset(0, -200));
        await settle(tester);
        await tester.tap(tile);
        await settle(tester);
      },
    ),
    (
      name: '6_night',
      he: 'מצב לילה\nוגלילה אוטומטית',
      en: 'Dark mode\nand automatic scrolling',
      now: DateTime(2026, 12, 24, 19),
      settings: {
        'v1.settings.theme_mode': 'dark',
        'v1.settings.auto_scroll': true,
      },
      open: (_, _) async {},
    ),
    (
      name: '7_calendar',
      he: 'לוח עברי\nוזמני היום',
      en: 'Hebrew calendar\nand the day\'s times',
      now: thursday,
      settings: {},
      open: (tester, _) => openTab(tester, 3),
    ),
    (
      name: '8_search',
      he: 'חיפוש בתפילות\nובתהילים',
      en: 'Search the prayers\nand Tehillim',
      now: thursday,
      settings: {},
      open: (tester, _) async {
        await openTab(tester, 0);
        await tester.tap(find.byIcon(Icons.search));
        await settle(tester);
        await tester.tap(find.text('מודים'));
        await settle(tester);
      },
    ),
  ];

  for (final isHebrew in [true, false]) {
    for (final shot in shots) {
      final language = isHebrew ? 'he' : 'en';
      testWidgets('$language ${shot.name}', (tester) async {
        tester.view
          ..physicalSize = _canvas
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        rootBundle.clear();
        SharedPreferences.setMockInitialValues({
          'v1.settings.app_language': language,
          'v1.settings.seen_banner': true,
          ...shot.settings,
        });
        final prefs = await SharedPreferences.getInstance();
        await tester.pumpWidget(ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            screenAwakeProvider.overrideWithValue(screenAwake),
            notificationSchedulerProvider.overrideWithValue(notifications),
            zmanimWidgetProvider.overrideWithValue(homeWidget),
            devDateTimeOverrideProvider.overrideWith((ref) => shot.now),
            showDevOverlayProvider.overrideWithValue(false),
          ],
          child: _Frame(
            caption: isHebrew ? shot.he : shot.en,
            isHebrew: isHebrew,
          ),
        ));
        await settle(tester);
        await shot.open(tester, isHebrew);
        expect(tester.takeException(), isNull);

        final dir = _dir;
        if (dir == null) return;
        final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('store')));
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 3);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('$dir/$language/${shot.name}.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(data!.buffer.asUint8List());
        });
      });
    }
  }
}

/// The app on a coloured page under a caption.
class _Frame extends StatelessWidget {
  const _Frame({required this.caption, required this.isHebrew});

  final String caption;
  final bool isHebrew;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        key: const ValueKey('store'),
        child: Directionality(
          textDirection: isHebrew ? TextDirection.rtl : TextDirection.ltr,
          child: ColoredBox(
            color: AppColors.light.primary,
            child: Column(
              children: [
                SizedBox(
                  height: _canvas.height - _phone.height - 0,
                  child: Center(
                    child: Text(
                      caption,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppTheme.uiFont,
                        color: AppColors.light.onPrimary,
                        fontSize: 34,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(32)),
                  child: SizedBox.fromSize(
                    size: _phone,
                    child: const MediaQuery(
                      data: MediaQueryData(
                        size: _phone,
                        padding: EdgeInsets.only(top: 14, bottom: 10),
                      ),
                      child: SmartSiddurApp(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
