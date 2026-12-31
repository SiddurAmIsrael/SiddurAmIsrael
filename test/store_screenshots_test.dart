import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siddur_am_israel_chai/presentation/app.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_locale.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/providers/device_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_theme.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/dev_overlay.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/menu_tile.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/side_menu.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/siddur_page.dart';

import 'support/app_harness.dart';

/// Renders the App Store screenshots of an iPhone (1320×2868) and of a 13-inch
/// iPad (2064×2752). They are written only when STORE_SHOTS names a folder:
/// `STORE_SHOTS=build/store flutter test test/store_screenshots_test.dart`
final String? _dir = Platform.environment['STORE_SHOTS'];

/// Assistant has no Cyrillic: a phone falls back to its own font, a test draws
/// squares. For the Russian pictures, name a folder with Assistant-*.ttf files
/// that include Cyrillic letters.
final String? _fontsDir = Platform.environment['STORE_FONTS'];

/// The picture is [canvas] at [ratio]; the app runs at [screen] and is shown
/// [width] wide, at the bottom.
typedef _Device = ({
  String folder,
  Size canvas,
  double ratio,
  Size screen,
  double width,
  double captionSize,
  List<String> shots,
});

const _devices = <_Device>[
  (
    folder: '',
    canvas: Size(440, 956),
    ratio: 3,
    screen: Size(402, 800),
    width: 402,
    captionSize: 34,
    shots: [
      'day',
      'today',
      'siddur',
      'tehillim',
      'blessings',
      'yahrzeit',
      'avot',
      'colors',
      'reminders',
      'calendar',
    ],
  ),
  (
    folder: 'ipad/',
    canvas: Size(1032, 1376),
    ratio: 2,
    screen: Size(1032, 1376),
    width: 900,
    captionSize: 54,
    // The pages that fill an iPad.
    shots: [
      'prayer',
      'today',
      'siddur',
      'tehillim',
      'blessings',
      'avot_chapter',
      'calendar',
      'night',
    ],
  ),
];

typedef _Shot = ({
  String name,
  Map<AppLanguage, String> caption,
  DateTime now,
  Map<String, Object> settings,
  Future<void> Function(WidgetTester tester, AppStrings s) open,
});

void main() {
  setUpAll(() => loadAppFonts(uiFontsDir: _fontsDir));

  final thursday = DateTime(2026, 12, 24, 13, 20);
  final roshChodesh = DateTime(2027, 2, 8, 9);

  Future<void> openTab(WidgetTester tester, int index) async {
    final side = find.descendant(
      of: find.byType(SideMenu),
      matching: find.byType(InkWell),
    );
    final bottom = find.byType(NavigationDestination);
    await tester.tap((side.evaluate().isEmpty ? bottom : side).at(index));
    await settle(tester);
  }

  Future<void> openSetting(
    WidgetTester tester,
    String part, [
    String? title,
  ]) async {
    await openTab(tester, 4);
    await tester.tap(find.widgetWithText(ListTile, part));
    await settle(tester);
    if (title == null) return;
    final tile = find.widgetWithText(ListTile, title);
    await tester.dragUntilVisible(
      tile,
      find.byType(ListView).hitTestable().last,
      const Offset(0, -200),
    );
    await settle(tester);
    await tester.tap(tile);
    await settle(tester);
  }

  Future<void> openBlessing(
    WidgetTester tester,
    AppStrings s,
    String key,
  ) async {
    await openTab(tester, 1);
    final tile = find.widgetWithText(MenuTile, s.t(key));
    await scrollTo(tester, tile);
    await tester.tap(tile);
    await settle(tester);
  }

  const tagline = {
    AppLanguage.hebrew: 'סידור ותהילים\nבלי פרסומות',
    AppLanguage.english: 'Siddur and Tehillim,\nno ads',
    AppLanguage.russian: 'Сидур и Теилим\nбез рекламы',
    AppLanguage.french: 'Siddour et Tehilim,\nsans pub',
    AppLanguage.spanish: 'Sidur y Tehilim\nsin anuncios',
  };

  final shots = <_Shot>[
    (
      name: 'day',
      caption: tagline,
      now: thursday,
      settings: {},
      open: (tester, _) => openTab(tester, 0),
    ),
    (
      name: 'today',
      caption: const {
        AppLanguage.hebrew: 'מה מיוחד היום?\nכתוב בראש התפילה',
        AppLanguage.english: 'What is special today,\nat the top of the prayer',
        AppLanguage.russian:
            'Что сегодня особенного?\nСказано в начале молитвы',
        AppLanguage.french: 'Ce qui change aujourd\'hui,\nen haut de la prière',
        AppLanguage.spanish: 'Lo especial de hoy,\nal comienzo del rezo',
      },
      now: roshChodesh,
      settings: {},
      open: (_, _) async {},
    ),
    (
      name: 'siddur',
      caption: const {
        AppLanguage.hebrew: 'חדש: תצוגה\nכמו בסידור מודפס',
        AppLanguage.english: 'New: set like\na printed siddur',
        AppLanguage.russian: 'Новое: страница\nкак в печатном сидуре',
        AppLanguage.french: 'Nouveau : comme dans\nun siddour imprimé',
        AppLanguage.spanish: 'Nuevo: como en\nun sidur impreso',
      },
      now: thursday,
      settings: {'v1.settings.page_design': 'siddur'},
      open: (tester, s) async {
        await openBlessing(tester, s, 'birkat_hamazon');
        await tester.dragUntilVisible(
          find.byType(SiddurHeading).at(1).hitTestable(),
          find.byType(CustomScrollView).last,
          const Offset(0, -60),
        );
        await settle(tester);
      },
    ),
    (
      name: 'tehillim',
      caption: const {
        AppLanguage.hebrew: 'כל ספר תהילים\nעם מעקב עד הסיום',
        AppLanguage.english: 'All of Tehillim,\ntracked until you finish',
        AppLanguage.russian: 'Вся книга Теилим\nс отметками до конца',
        AppLanguage.french: 'Tout le livre des Tehilim,\nsuivi jusqu\'à la fin',
        AppLanguage.spanish: 'Todo Tehilim,\ncon su avance hasta el final',
      },
      now: thursday,
      settings: {
        'v1.reading.tehillim_progress':
            '{"read":[1,2,3,4,5,6,7,8,9],"completed":1}',
      },
      open: (tester, _) => openTab(tester, 2),
    ),
    (
      name: 'blessings',
      caption: const {
        AppLanguage.hebrew: 'ברכות, קידוש\nוהבדלה',
        AppLanguage.english: 'Blessings, Kiddush\nand Havdalah',
        AppLanguage.russian: 'Благословения,\nКидуш и Авдала',
        AppLanguage.french: 'Bénédictions,\nKiddouch et Havdala',
        AppLanguage.spanish: 'Bendiciones,\nKidush y Havdalá',
      },
      now: thursday,
      settings: {},
      open: (tester, _) => openTab(tester, 1),
    ),
    (
      name: 'yahrzeit',
      caption: const {
        AppLanguage.hebrew: 'יארצייט: רושמים פעם אחת\nוזוכרים בכל שנה',
        AppLanguage.english: 'Yahrzeits: enter once,\nremember every year',
        AppLanguage.russian: 'Йорцайт: запишите раз,\nпомните каждый год',
        AppLanguage.french: 'Yahrzeit : noté une fois,\nrappelé chaque année',
        AppLanguage.spanish:
            'Yahrzeit: se anota una vez,\nse recuerda cada año',
      },
      now: thursday,
      settings: {
        'v1.settings.reminders': ['yahrzeit'],
        'v1.reading.yahrzeits':
            '[{"name":"אברהם בן יצחק","year":5771,"month":11,"day":10,"adar":null},'
            '{"name":"רבקה בת שרה","year":5779,"month":1,"day":21,"adar":null}]',
      },
      open: (tester, s) =>
          openSetting(tester, s.t('section_my_prayer'), s.t('yahrzeits')),
    ),
    (
      name: 'avot',
      caption: const {
        AppLanguage.hebrew: 'פרקי אבות\nוהפרק של השבוע',
        AppLanguage.english: 'Pirkei Avot, with\nthe chapter of the week',
        AppLanguage.russian: 'Пиркей Авот\nи глава недели',
        AppLanguage.french: 'Pirké Avot, avec\nle chapitre de la semaine',
        AppLanguage.spanish: 'Pirké Avot, con\nel capítulo de la semana',
      },
      now: DateTime(2027, 5, 5, 13),
      settings: {},
      open: (tester, s) => openBlessing(tester, s, 'pirkei_avot'),
    ),
    (
      name: 'avot_chapter',
      caption: const {
        AppLanguage.hebrew: 'פרקי אבות\nוהפרק של השבוע',
        AppLanguage.english: 'Pirkei Avot, with\nthe chapter of the week',
        AppLanguage.russian: 'Пиркей Авот\nи глава недели',
        AppLanguage.french: 'Pirké Avot, avec\nle chapitre de la semaine',
        AppLanguage.spanish: 'Pirké Avot, con\nel capítulo de la semana',
      },
      now: DateTime(2027, 5, 5, 13),
      settings: {},
      open: (tester, s) async {
        await openBlessing(tester, s, 'pirkei_avot');
        await tester.tap(find.byType(MenuTile).hitTestable().first);
        await settle(tester);
      },
    ),
    (
      name: 'prayer',
      caption: tagline,
      now: thursday,
      settings: {'v1.settings.page_design': 'siddur'},
      open: (_, _) async {},
    ),
    (
      name: 'night',
      caption: const {
        AppLanguage.hebrew: 'מצב לילה\nוגלילה אוטומטית',
        AppLanguage.english: 'Dark mode\nand automatic scrolling',
        AppLanguage.russian: 'Тёмный режим\nи автопрокрутка',
        AppLanguage.french: 'Mode sombre\net défilement automatique',
        AppLanguage.spanish: 'Modo oscuro y\ndesplazamiento automático',
      },
      now: DateTime(2026, 12, 24, 19),
      settings: {
        'v1.settings.theme_mode': 'dark',
        'v1.settings.auto_scroll': true,
      },
      open: (_, _) async {},
    ),
    (
      name: 'colors',
      caption: const {
        AppLanguage.hebrew: '13 ערכות צבעים\nושבעה גופנים',
        AppLanguage.english: '13 colour sets\nand 7 fonts',
        AppLanguage.russian: '13 цветовых наборов\nи 7 шрифтов',
        AppLanguage.french: '13 palettes de couleurs\net 7 polices',
        AppLanguage.spanish: '13 combinaciones de color\ny 7 letras',
      },
      now: thursday,
      settings: {'v1.settings.color_theme': 'green'},
      open: (tester, s) =>
          openSetting(tester, s.t('section_look'), s.t('color_theme')),
    ),
    (
      name: 'reminders',
      caption: const {
        AppLanguage.hebrew: 'תזכורות לזמני היום\nלא בשבת ובחג',
        AppLanguage.english: 'Reminders,\nnever on Shabbat',
        AppLanguage.russian: 'Напоминания,\nно не в Шабат',
        AppLanguage.french: 'Des rappels,\njamais Chabbat',
        AppLanguage.spanish: 'Recordatorios,\nnunca en Shabat',
      },
      now: thursday,
      settings: {
        'v1.settings.reminders': [
          'sofZmanShma',
          'candleLighting',
          'kiddushLevana',
        ],
      },
      open: (tester, s) => openSetting(tester, s.t('reminders')),
    ),
    (
      name: 'calendar',
      caption: const {
        AppLanguage.hebrew: 'לוח עברי\nוזמני היום',
        AppLanguage.english: 'Hebrew calendar\nand the day\'s times',
        AppLanguage.russian: 'Еврейский календарь\nи времена дня',
        AppLanguage.french: 'Calendrier hébraïque\net horaires du jour',
        AppLanguage.spanish: 'Calendario hebreo\ny horarios del día',
      },
      now: thursday,
      settings: {},
      open: (tester, _) => openTab(tester, 3),
    ),
  ];

  final pictures = [
    for (final device in _devices)
      for (final lang in AppLanguage.values)
        for (final (i, name) in device.shots.indexed)
          (
            device,
            lang,
            shots.firstWhere((s) => s.name == name),
            '${'${i + 1}'.padLeft(2, '0')}_$name',
          ),
  ];
  for (final (device, lang, shot, file) in pictures) {
    final language = lang.code;
    testWidgets('${device.folder}$language $file', (tester) async {
      tester.view
        ..physicalSize = device.canvas
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      rootBundle.clear();
      SharedPreferences.setMockInitialValues({
        'v1.settings.app_language': language,
        'v1.settings.seen_banner': true,
        // Out of respect, no holy Name in a picture that serves as an advert.
        'v1.settings.show_divine_names': false,
        ...shot.settings,
      });
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            screenAwakeProvider.overrideWithValue(screenAwake),
            notificationSchedulerProvider.overrideWithValue(notifications),
            zmanimWidgetProvider.overrideWithValue(homeWidget),
            devDateTimeOverrideProvider.overrideWith((ref) => shot.now),
            showDevOverlayProvider.overrideWithValue(false),
          ],
          child: _Frame(
            device: device,
            caption: shot.caption[lang]!,
            direction: lang.direction,
          ),
        ),
      );
      await settle(tester);
      await shot.open(tester, AppStrings(lang));
      expect(tester.takeException(), isNull);

      final dir = _dir;
      if (dir == null) return;
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('store')),
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: device.ratio);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        final png = File('$dir/${device.folder}$language/$file.png');
        await png.parent.create(recursive: true);
        await png.writeAsBytes(data!.buffer.asUint8List());
      });
    });
  }
}

/// The app on a coloured page under a caption.
class _Frame extends StatelessWidget {
  const _Frame({
    required this.device,
    required this.caption,
    required this.direction,
  });

  final _Device device;
  final String caption;
  final TextDirection direction;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    key: const ValueKey('store'),
    child: Directionality(
      textDirection: direction,
      child: ColoredBox(
        color: AppColors.light.primary,
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      caption,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppTheme.uiFont,
                        color: AppColors.light.onPrimary,
                        fontSize: device.captionSize,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              width: device.width,
              child: FittedBox(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(32),
                  ),
                  child: SizedBox.fromSize(
                    size: device.screen,
                    child: MediaQuery(
                      data: MediaQueryData(
                        size: device.screen,
                        padding: const EdgeInsets.only(top: 14, bottom: 10),
                      ),
                      child: const SmartSiddurApp(),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
