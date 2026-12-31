import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siddur_am_israel_chai/domain/entities/user_context.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const nuscachim = ['ashkenaz', 'sfard', 'edot_mizrach', 'chabad'];

  String letters(String text) => text
      .replaceAll('־', ' ')
      .replaceAll(RegExp('[^א-ת \n]'), '')
      .replaceAll(RegExp(' +'), ' ');

  Future<String> text(String nusach, Zimmun zimmun, MealType meal,
      {String gender = 'male'}) async {
    SharedPreferences.setMockInitialValues({
      'v1.settings.nusach': nusach,
      'v1.settings.gender': gender,
    });
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider
          .overrideWithValue(await SharedPreferences.getInstance()),
      devDateTimeOverrideProvider
          .overrideWith((ref) => DateTime(2026, 12, 23, 12)),
    ]);
    addTearDown(c.dispose);
    c.read(zimmunProvider.notifier).set(zimmun);
    c.read(mealTypeProvider.notifier).set(meal);
    final segments = await c.read(birkatHamazonProvider.future);
    return letters([for (final s in segments) s.resolvedText].join('\n'));
  }

  const wine = 'בורא פרי הגפן';
  const lastOfSeven = 'אשר ברא ששון ושמחה';
  const firstOfSeven = 'שהכל ברא לכבודו';
  const joy = 'שהשמחה במעונו';

  for (final nusach in nuscachim) {
    group(nusach, () {
      test('the zimmun follows the number of people', () async {
        final alone = await text(nusach, Zimmun.individual, MealType.regular);
        expect(alone, isNot(contains('שאכלנו משלו')));

        final three = await text(nusach, Zimmun.three, MealType.regular);
        expect(three, contains('נברך שאכלנו משלו'));
        expect(three, isNot(contains('נברך אלהינו')));

        final ten = await text(nusach, Zimmun.ten, MealType.regular);
        expect(ten, contains('נברך אלהינו שאכלנו משלו'));
        expect(ten, isNot(contains('נברך שאכלנו')));
      });

      test('Sheva Berachot with ten', () async {
        final ten = await text(nusach, Zimmun.ten, MealType.shevaBrachot);
        expect(ten, contains('נברך אלהינו $joy'));
        expect(ten, isNot(contains('נברך אלהינו שאכלנו')));
        expect(firstOfSeven.allMatches(ten), hasLength(1));
        expect(lastOfSeven.allMatches(ten), hasLength(1));
        expect(wine.allMatches(ten), hasLength(1));
        expect(ten.indexOf(wine), greaterThan(ten.indexOf(lastOfSeven)));
      });

      test('with three only Asher Bara and the wine', () async {
        final three = await text(nusach, Zimmun.three, MealType.shevaBrachot);
        expect(three, contains('נברך $joy'));
        expect(three, isNot(contains('נברך אלהינו')));
        expect(three, isNot(contains('דוי הסר')));
        expect(three, isNot(contains(firstOfSeven)));
        expect(lastOfSeven.allMatches(three), hasLength(1));
        expect(wine.allMatches(three), hasLength(1));
      });

      test('the wine is blessed with a zimmun only', () async {
        for (final zimmun in Zimmun.values) {
          for (final meal in MealType.values) {
            final all = await text(nusach, zimmun, meal);
            expect(wine.allMatches(all),
                hasLength(zimmun == Zimmun.individual ? 0 : 1),
                reason: '${zimmun.name} ${meal.name}');
            if (zimmun == Zimmun.individual) {
              expect(all, isNot(contains('שאכלנו משלו')), reason: meal.name);
              expect(all, isNot(contains(lastOfSeven)), reason: meal.name);
            }
          }
        }
      });

      test('Brit Milah adds its blessings', () async {
        final ten = await text(nusach, Zimmun.ten, MealType.britMilah);
        expect(ten, contains('נברך אלהינו שאכלנו משלו'));
        expect(ten, isNot(contains(firstOfSeven)));
        if (nusach == 'edot_mizrach') {
          expect(ten, contains('אבי הבן'));
        } else if (nusach == 'chabad') {
          // Its siddur adds only the blessings near the end.
          expect(ten, contains('אבי הילד ואמו'));
        } else {
          expect(ten, contains('נודה לשמך בתוך אמוני'));
          expect(ten, contains('אבי הילד ואמו'));
          expect(await text(nusach, Zimmun.individual, MealType.britMilah),
              isNot(contains('נודה לשמך בתוך אמוני')));
        }
      });
    });
  }

  test('Ashkenaz and Sfard bless the table before "us and all that is ours"',
      () async {
    for (final nusach in ['ashkenaz', 'sfard']) {
      final man = await text(nusach, Zimmun.individual, MealType.regular);
      final at = man.indexOf('הרחמן הוא יברך אותי');
      expect(at, isNonNegative, reason: nusach);
      expect(man, contains('ואת אשתי'));
      expect(man, contains('הרחמן הוא יברך את אבי מורי'));
      expect(man.indexOf('אותנו ואת כל אשר לנו'), greaterThan(at));

      final woman = await text(nusach, Zimmun.individual, MealType.regular,
          gender: 'female');
      expect(woman, contains('ואת בעלי'));
      expect(woman, isNot(contains('ואת אשתי')));
    }
  });
}
