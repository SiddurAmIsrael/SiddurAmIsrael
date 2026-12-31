import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siddur_am_israel_chai/presentation/constants/prayer_sections.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';

const _all = ['ashkenaz', 'sfard', 'edot_mizrach', 'chabad'];

/// The places that can be jumped to, in the prayers as they are said.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<List<String>> places(
    String nusach,
    DateTime day, {
    bool isMincha = false,
    bool isMaariv = false,
  }) async {
    SharedPreferences.setMockInitialValues({
      'v1.settings.nusach': nusach,
      'v1.settings.with_minyan': true,
      'v1.settings.is_in_israel': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        devDateTimeOverrideProvider.overrideWith(
          (ref) => DateTime(
            day.year,
            day.month,
            day.day,
            isMaariv
                ? 21
                : isMincha
                ? 14
                : 8,
          ),
        ),
      ],
    );
    addTearDown(c.dispose);
    final counts = <String, int>{};
    final groups = <String>{};
    final segments = await c.read(
      (isMaariv
              ? maarivProvider
              : isMincha
              ? minchaProvider
              : shacharitProvider)
          .future,
    );
    return [
      for (final s in segments)
        if (findPrayerSection(
              s.id,
              counts.update(s.id, (n) => n + 1, ifAbsent: () => 0),
              groups,
            )
            case final place?)
          place.label,
    ];
  }

  test('every place is looked for by a segment that a prayer has', () {
    final templates = [
      for (final f in Directory(
        'assets/prayers/templates',
      ).listSync(recursive: true))
        if (f is File && f.path.endsWith('.json')) f.readAsStringSync(),
    ].join();
    for (final place in prayerSections) {
      expect(templates, contains('"${place.segmentId}"'));
    }
  });

  for (final nusach in _all) {
    test('$nusach: the places of a weekday', () async {
      final shacharit = await places(nusach, DateTime(2027, 1, 7)); // Thursday
      expect(shacharit.toSet(), {
        'השכמת הבוקר',
        'עטיפת טלית',
        'סדר הנחת תפילין',
        'ברכות השחר',
        'פרשת העקידה',
        'איזהו מקומן',
        'רבי ישמעאל',
        'קדיש דרבנן',
        'פסוקי דזמרה',
        'ברוך שאמר',
        'אשרי יושבי ביתך',
        'ישתבח',
        'יוצר אור',
        'קריאת שמע',
        'עמידה',
        'קדושה',
        'מודים דרבנן',
        'ברכת כהנים',
        'תחנון',
        'קריאת התורה',
        'אשרי',
        'שיר של יום',
        'אין כאלקינו',
        'עלינו לשבח',
      });
      expect(shacharit.toSet(), hasLength(shacharit.length));

      expect(await places(nusach, DateTime(2027, 1, 7), isMincha: true), [
        'אשרי יושבי ביתך',
        'עמידה',
        'קדושה',
        'מודים דרבנן',
        'תחנון',
        'עלינו לשבח',
      ]);
    });

    test('$nusach: Musaf has one Kedushah of its own', () async {
      for (final day in [
        DateTime(2027, 2, 8), // Rosh Chodesh
        DateTime(2027, 4, 26), // Chol HaMoed Pesach
        DateTime(2026, 9, 29), // Chol HaMoed Sukkot
        DateTime(2026, 10, 2), // Hoshana Rabbah
      ]) {
        final all = await places(nusach, day);
        expect(all.where((l) => l == 'קדושה'), hasLength(1), reason: '$day');
        expect(
          all.where((l) => l == 'קדושה במוסף'),
          hasLength(1),
          reason: '$day',
        );
        expect(all.indexOf('קדושה במוסף'), greaterThan(all.indexOf('מוסף')));
      }
    });

    test('$nusach: the Selichot of every fast', () async {
      for (final day in [
        DateTime(2026, 9, 14), // Tzom Gedaliah
        DateTime(2026, 12, 20), // 10 Tevet
        DateTime(2027, 3, 22), // Fast of Esther
        DateTime(2027, 7, 22), // 17 Tammuz
      ]) {
        final all = await places(nusach, day);
        expect(all.where((l) => l == 'סליחות'), hasLength(1), reason: '$day');
        expect(all, contains('תחנון'), reason: '$day');
      }
    });
  }

  for (final nusach in _all) {
    test('$nusach: what is said only on some days', () async {
      final tenDays = DateTime(2026, 9, 16);
      for (final isMincha in [false, true]) {
        final all = await places(nusach, tenDays, isMincha: isMincha);
        expect(all.where((l) => l == 'אבינו מלכנו'), hasLength(1));
      }
      expect(
        await places(nusach, DateTime(2027, 1, 7)),
        isNot(contains('אבינו מלכנו')),
      );

      expect(
        await places(nusach, DateTime(2027, 3, 23)),
        contains('מגילת אסתר'),
      );
      for (final day in [
        for (var d = 28; d <= 30; d++) DateTime(2026, 9, d),
        DateTime(2026, 10),
        DateTime(2026, 10, 2),
      ]) {
        final all = await places(nusach, day);
        for (final place in ['נטילת לולב', 'הושענות']) {
          expect(
            all.where((l) => l == place),
            hasLength(1),
            reason: '$place $day',
          );
        }
        expect(all.indexOf('נטילת לולב'), lessThan(all.indexOf('הלל')));
      }
    });

    test('$nusach: the Megillah and the Omer at night', () async {
      expect(
        await places(nusach, DateTime(2027, 3, 22), isMaariv: true),
        contains('מגילת אסתר'),
      );
      final omer = await places(nusach, DateTime(2027, 5, 11), isMaariv: true);
      expect(omer.where((l) => l == 'ספירת העומר'), hasLength(1));
      expect(
        await places(nusach, DateTime(2027, 1, 6), isMaariv: true),
        isNot(contains('ספירת העומר')),
      );
    });
  }

  test('the Selichot of Bahab', () async {
    for (final nusach in ['ashkenaz', 'sfard']) {
      var days = 0;
      for (var d = 9; d <= 25; d++) {
        final day = DateTime(2027, 5, d);
        final all = await places(nusach, day);
        final count = all.where((l) => l == 'סליחות').length;
        expect(count, lessThanOrEqualTo(1), reason: '$day');
        days += count;
      }
      expect(days, 3, reason: nusach);
    }
  });
}
