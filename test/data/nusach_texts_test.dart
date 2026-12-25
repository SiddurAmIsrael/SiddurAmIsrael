import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/data/datasources/local/prayer_local_datasource.dart';
import 'package:siddur_am_israel_chai/data/repositories/prayer_repository_impl.dart';
import 'package:siddur_am_israel_chai/domain/entities/assembled_segment.dart';
import 'package:siddur_am_israel_chai/domain/entities/user_context.dart';
import 'package:siddur_am_israel_chai/domain/services/prayer_assembler.dart';

/// Wording that tells the nuscachim apart, checked against siddurim of each
/// one. Compared by letters only.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final assembler = PrayerAssembler(
    PrayerRepositoryImpl(PrayerLocalDatasource()),
  );

  String letters(String text) => text
      .replaceAll('־', ' ')
      .replaceAll(RegExp('[^א-ת \n]'), '')
      .replaceAll(RegExp(r'\s+'), ' ');

  Future<String> prayer(
    String template,
    String nusach, [
    List<String> flags = const [],
  ]) async {
    final segments = await assembler.assemble(
      templateId: template,
      userContext: UserContext(
        nusach: nusach,
        activeFlags: ['with_minyan', ...flags],
      ),
    );
    return letters(
      [for (final AssembledSegment s in segments) s.resolvedText].join('\n'),
    );
  }

  Future<String> shacharit(String nusach, [List<String> flags = const []]) =>
      prayer('shacharit_$nusach', nusach, ['service_shacharit', ...flags]);

  test('the blessing before Shema is that of the morning', () async {
    expect(await shacharit('ashkenaz'), contains('אהבה רבה אהבתנו'));
    for (final nusach in ['sfard', 'edot_mizrach']) {
      final text = await shacharit(nusach);
      expect(text, contains('אהבת עולם אהבתנו יהוה אלהינו'), reason: nusach);
      expect(text, isNot(contains('אהבת עולם בית ישראל')), reason: nusach);
      expect(
        await prayer('maariv_$nusach', nusach),
        contains('אהבת עולם בית ישראל'),
        reason: nusach,
      );
    }
  });

  test('every nusach has the whole of Hodu and the closing verses', () async {
    for (final nusach in ['ashkenaz', 'sfard', 'edot_mizrach']) {
      final text = await shacharit(nusach);
      for (final phrase in [
        'ומשפטי פיהו',
        'ובנביאי אל תרעו',
        'תנו עז לאלהים',
        'ואני בחסדך בטחתי',
        'ברוך יהוה לעולם אמן ואמן',
      ]) {
        expect(text, contains(phrase), reason: '$nusach: $phrase');
      }
      expect(
        'כל הנשמה תהלל יה הללויה כל הנשמה תהלל יה'.allMatches(text),
        isNotEmpty,
        reason: nusach,
      );
    }
  });

  test('Psalm 130 is added in the Ten Days only', () async {
    for (final nusach in ['ashkenaz', 'sfard', 'edot_mizrach']) {
      const psalm = 'ממעמקים קראתיך';
      expect(await shacharit(nusach), isNot(contains(psalm)));
      expect(
        await shacharit(nusach, ['aseret_yemei_teshuva']),
        contains(psalm),
      );
    }
  });

  group('Kaddish', () {
    test('Edot HaMizrach', () async {
      final text = await prayer('kaddish_titkabal', 'edot_mizrach');
      expect(text, contains('ויצמח פרקנה ויקרב משיחה'));
      expect(text, contains('חיים ושבע וישועה ונחמה ושיזבא'));
      expect(text, contains('הוא ברחמיו יעשה שלום'));
    });

    test('Ashkenaz has no ויצמח פורקניה', () async {
      expect(
        await prayer('kaddish_titkabal', 'ashkenaz'),
        isNot(contains('ויצמח')),
      );
    });

    test('Kaddish DeRabbanan says יהא שלמא once', () async {
      for (final nusach in ['ashkenaz', 'sfard', 'edot_mizrach']) {
        final text = await prayer('kaddish_derabanan', nusach);
        expect(
          'יהא שלמא רבא מן שמיא'.allMatches(text),
          hasLength(1),
          reason: nusach,
        );
      }
    });
  });

  test('the Amidah follows its nusach', () async {
    final mizrach = await prayer('amidah', 'edot_mizrach');
    expect(mizrach, contains('והעלה ארוכה ומרפא לכל תחלואינו'));
    expect(mizrach, contains('ואחרי מצותיך תרדף נפשי'));
    final sfard = await prayer('amidah', 'sfard');
    expect(sfard, contains('וכסא דוד עבדך מהרה'));
    expect(sfard, contains('ויתנשא שמך מלכנו'));
    final ashkenaz = await prayer('amidah', 'ashkenaz');
    expect(ashkenaz, contains('והעלה רפואה שלמה לכל מכותינו'));
  });

  test('"כי שם" is said before the Amidah of Mincha and Musaf only', () async {
    const phrase = 'כי שם יהוה אקרא';
    expect(
      await prayer('amidah', 'ashkenaz', ['service_shacharit']),
      isNot(contains(phrase)),
    );
    expect(
      await prayer('maariv_ashkenaz', 'ashkenaz'),
      isNot(contains(phrase)),
    );
    expect(
      await prayer('mincha', 'ashkenaz', ['service_mincha']),
      contains(phrase),
    );
    expect(
      await prayer('amidah_musaf', 'sfard', [
        'service_shacharit',
        'rosh_chodesh',
      ]),
      contains(phrase),
    );
  });

  test('outside Israel Maariv of Ashkenaz has the fifth blessing', () async {
    final text = letters(
      [
        for (final id in ['baruch_hashem_leolam_arvit', 'yiru_einenu'])
          File(
            'assets/prayers/maariv/birkot_kriat_shema/common/$id.json',
          ).readAsStringSync(),
      ].join(),
    );
    expect(text, contains('וירא כל העם ויפלו'));
    expect(text, contains('המלך בכבודו תמיד ימלוך עלינו'));
  });

  test('the Megillah keeps the letters written large and small', () {
    final text = letters(
      File(
        'assets/prayers/purim/common/megillah_esther.json',
      ).readAsStringSync(),
    );
    expect(text, contains('ואת ויזתא'));
    expect(text, contains('ותכתב אסתר המלכה'));
  });

  test('the Name is always vowelled in the usual way', () {
    final names = RegExp('(?<![א-ת֑-ׇ])י[֑-ׇ]*[וה][וה֑-ׇ]{3,}(?![א-ת])');
    final marks = RegExp('[֑-ֽ֯ׄ-ׇ]');
    final odd = <String>{};
    for (final file
        in Directory('assets/prayers')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.json'))) {
      final content = jsonEncode(jsonDecode(file.readAsStringSync()));
      for (final m in names.allMatches(content)) {
        final bare = m[0]!.replaceAll(RegExp('[^א-ת]'), '');
        if (bare.length > 4)
          odd.add('${file.path}: ${m[0]!.replaceAll(marks, '')}');
      }
    }
    expect(odd, isEmpty);
  });
}
