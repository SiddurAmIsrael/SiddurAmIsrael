import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/core/data/cities.dart';
import 'package:siddur_am_israel_chai/data/datasources/device/location_datasource.dart';
import 'package:siddur_am_israel_chai/domain/entities/city.dart';
import 'package:siddur_am_israel_chai/domain/entities/page_design.dart';
import 'package:siddur_am_israel_chai/domain/entities/user_context.dart';
import 'package:siddur_am_israel_chai/presentation/app_shell.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_locale.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/pages/setup/setup_screen.dart';
import 'package:siddur_am_israel_chai/presentation/providers/calendar_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';

import '../../support/app_harness.dart';

class _FakeLocation implements LocationDatasource {
  const _FakeLocation(this.city);

  final City? city;

  @override
  Future<City?> currentCity() async => city;
}

void main() {
  setUpAll(loadAppFonts);

  final morning = DateTime(2027, 1, 5, 8);

  Future<ProviderContainer> start(
    WidgetTester tester, {
    String language = 'he',
    Size size = const Size(390, 844),
    List<Override> overrides = const [],
  }) async {
    await pumpApp(
      tester,
      now: morning,
      size: size,
      settings: {
        'v1.settings.setup_done': false,
        'v1.settings.app_language': language,
      },
      overrides: overrides,
    );
    return ProviderScope.containerOf(tester.element(find.byType(SetupScreen)));
  }

  Future<void> tap(WidgetTester tester, String text) async {
    final target = find.text(text);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  FilledButton button(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byType(FilledButton));

  testWidgets('every answer is saved, and the prayer opens', (tester) async {
    final app = await start(tester);
    expect(find.byType(AppShell), findsNothing);
    await shot(tester, 'setup_1');
    await tap(tester, 'להתחיל');

    expect(button(tester).onPressed, isNull, reason: 'no nusach was chosen');
    expect(find.text('דילוג'), findsNothing);
    await tap(tester, 'ספרד');
    await shot(tester, 'setup_2');
    await tap(tester, 'המשך');

    await shot(tester, 'setup_3');
    await tap(tester, 'אישה');
    await tap(tester, 'ביחיד');
    await tap(tester, 'המשך');

    await shot(tester, 'setup_4');
    await tap(tester, 'עוד ערים');
    await tester.scrollUntilVisible(
      find.text('לונדון'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tap(tester, 'לונדון');
    await shot(tester, 'setup_4_london');
    await tap(tester, 'המשך');

    await tap(tester, 'כמו סידור');
    await shot(tester, 'setup_5');
    expect(find.text('לתפילת שחרית'), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    await settle(tester);

    expect(find.byType(SetupScreen), findsNothing);
    expect(find.byType(AppShell), findsOneWidget);
    final settings = app.read(settingsRepositoryProvider);
    expect(settings.getIsSetupDone(), isTrue);
    expect(settings.getHasSeenSettingsBanner(), isTrue);
    expect(settings.getNusach(), 'sfard');
    expect(settings.getGender(), Gender.female);
    expect(settings.getWithMinyan(), isFalse);
    expect(settings.getLocationCityId(), 'london');
    expect(settings.getPageDesign(), PageDesign.siddur);
  });

  testWidgets('skipping keeps the nusach that was chosen', (tester) async {
    final app = await start(tester);
    await tap(tester, 'להתחיל');
    await tap(tester, 'חב״ד');
    await tap(tester, 'המשך');
    await tester.tap(find.text('דילוג'));
    await settle(tester);

    expect(find.byType(AppShell), findsOneWidget);
    expect(app.read(nusachProvider), 'chabad');
    expect(app.read(withMinyanProvider), isTrue);
  });

  testWidgets('the way back leads to the step before', (tester) async {
    await start(tester);
    await tap(tester, 'להתחיל');
    await tap(tester, 'אשכנז');
    await tap(tester, 'המשך');
    await tester.tap(find.byTooltip('חזרה'));
    await tester.pumpAndSettle();
    expect(find.text('באיזה נוסח מתפללים?'), findsOneWidget);
    expect(button(tester).onPressed, isNotNull);

    // The back gesture of the system does the same.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('ברוכים הבאים'), findsOneWidget);
  });

  testWidgets('the language changes at once, until then it is that of the '
      'device', (tester) async {
    final app = await start(tester, language: 'en');
    expect(find.text('Welcome'), findsOneWidget);

    tester.platformDispatcher.localesTestValue = const [Locale('ru', 'RU')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpAndSettle();
    expect(app.read(appLanguageProvider), 'ru');

    await tap(tester, 'Français');
    expect(find.text('Bienvenue'), findsOneWidget);
    tester.platformDispatcher.localesTestValue = const [Locale('es')];
    await tester.pumpAndSettle();
    expect(app.read(appLanguageProvider), 'fr', reason: 'chosen by the user');
  });

  group('the location of the device', () {
    Future<ProviderContainer> atPlace(WidgetTester tester, City? found) async {
      final app = await start(
        tester,
        overrides: [
          locationDatasourceProvider.overrideWithValue(_FakeLocation(found)),
        ],
      );
      await tap(tester, 'להתחיל');
      await tap(tester, 'ספרד');
      await tap(tester, 'המשך');
      await tap(tester, 'המשך');
      expect(app.read(locationModeProvider), 'city', reason: 'not asked yet');
      await tap(tester, 'המיקום הנוכחי');
      return app;
    }

    testWidgets('is used once it is found', (tester) async {
      final app = await atPlace(tester, cityById('haifa'));
      expect(find.text('המיקום התקבל'), findsOneWidget);
      expect(app.read(effectiveCityProvider).id, 'haifa');

      await tap(tester, 'תל אביב');
      expect(app.read(locationModeProvider), 'city');
      expect(app.read(effectiveCityProvider).id, 'tel_aviv');
    });

    testWidgets('gives way to a city when it is refused', (tester) async {
      final app = await atPlace(tester, null);
      expect(find.textContaining('לא התקבל מיקום'), findsOneWidget);
      expect(app.read(locationModeProvider), 'city');
      expect(app.read(effectiveCityProvider).id, 'jerusalem');
    });
  });

  for (final language in AppLanguage.values) {
    testWidgets('fits a small phone with large text, and an iPad: '
        '${language.code}', (tester) async {
      final s = AppStrings(language);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final size in const [Size(320, 568), Size(1032, 1376)]) {
        await start(tester, language: language.code, size: size);
        for (var step = 0; step < 5; step++) {
          if (step == 1) await tap(tester, s.t('nusach_sfard'));
          expect(tester.takeException(), isNull, reason: '$size step $step');
          await shot(tester, 'setup_${language.code}_${size.width}_$step');
          if (step < 4) {
            await tester.tap(find.byType(FilledButton));
            await tester.pumpAndSettle();
          }
        }
        await tester.pumpWidget(const SizedBox());
      }
    });
  }
}
