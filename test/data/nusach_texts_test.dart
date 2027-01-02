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
        activeFlags: [...flags],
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

  test('before the Akeidah and the daily offering, in every nusach', () async {
    const plea = 'זכרנו בזכרון טוב';
    for (final nusach in ['ashkenaz', 'sfard', 'edot_mizrach', 'chabad']) {
      final text = await shacharit(nusach);
      final opening = text.indexOf(plea);
      expect(opening, isNonNegative, reason: nusach);
      expect(opening, lessThan(text.indexOf('ויהי אחר הדברים האלה')));
      final mercy = text.indexOf('שתרחם עלינו ותמח');
      expect(mercy, isNonNegative, reason: nusach);
      expect(mercy, lessThan(text.indexOf('צו את בני ישראל')));
    }
    expect(
      await shacharit('edot_mizrach'),
      allOf(
        contains('$plea מלפניך ופקדנו'),
        contains('ותמחול לנו את כל חטאתינו'),
      ),
    );
  });

  test('Edot HaMizrach says both prayers after the Akeidah', () async {
    final text = await shacharit('edot_mizrach');
    final places = [
      'וישב אברהם בבאר שבע',
      'תזכור לנו עקדתו של יצחק',
      'רבונו של עולם כמו שכבש אברהם אבינו',
      'ביתי בית תפלה יקרא לכל העמים',
      'לעולם יהא אדם ירא שמים',
    ].map(text.indexOf).toList();
    expect(places, everyElement(isNonNegative));
    expect(places, [...places]..sort());
  });

  // The siddurim of Edot HaMizrach print אלו דברים between the Akeidah and
  // לעולם יהא אדם; the others say it with the blessings of the Torah.
  test('אלו דברים is said once, in the place of each nusach', () async {
    for (final nusach in ['ashkenaz', 'sfard', 'edot_mizrach', 'chabad']) {
      final text = await shacharit(nusach);
      const mishnah = 'אלו דברים שאין להם שעור';
      expect(mishnah.allMatches(text), hasLength(1), reason: nusach);
      final afterAkeidah =
          text.indexOf(mishnah) > text.indexOf('וישב אברהם בבאר שבע');
      expect(afterAkeidah, nusach == 'edot_mizrach', reason: nusach);
      expect(
        text.indexOf(mishnah),
        lessThan(text.indexOf('לעולם יהא אדם ירא שמים')),
        reason: nusach,
      );
    }
  });

  test('every nusach has the whole of Hodu and the closing verses', () async {
    for (final nusach in ['ashkenaz', 'sfard', 'edot_mizrach', 'chabad']) {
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

  // Shulchan Aruch, Orach Chaim 66 (Berachot 14b): אמת is joined to Shema and not repeated.
  test('אמת is said once between Shema and ויציב', () async {
    for (final nusach in [
      'ashkenaz',
      'sfard',
      'edot_mizrach',
      'chabad',
    ]) {
      final text = await shacharit(nusach);
      expect(text, contains('יהוה אלהיכם אמת ויציב ונכון'), reason: nusach);
      expect(text, isNot(contains('אמת ויציב ונכון אמת')), reason: nusach);
      expect(text, isNot(contains('אמת אמת')), reason: nusach);
    }
  });

  test('with Musaf: one Psalm of the day, the Torah back before Musaf',
      () async {
    const days = {
      'Rosh Chodesh': ['rosh_chodesh', 'half_hallel', 'kriat_hatorah_rc'],
      'Chol HaMoed': ['chol_hamoed_sukkot', 'full_hallel'],
    };
    for (final nusach in [
      'ashkenaz',
      'sfard',
      'edot_mizrach',
      'chabad',
    ]) {
      for (final MapEntry(key: day, value: flags) in days.entries) {
        final segments = await assembler.assemble(
          templateId: 'shacharit_$nusach',
          userContext: UserContext(nusach: nusach, activeFlags: [
            'service_shacharit',
            'day_monday',
            'kriat_hatorah',
            'musaf_day',
            'musaf_content',
            'hallel_with_musaf',
            'skip_tachanun',
            ...flags,
          ]),
        );
        final ids = [for (final s in segments) s.id];
        final reason = '$nusach $day';
        int count(String id) => ids.where((i) => i == id).length;
        expect(count('shir_shel_yom_monday'), 1, reason: reason);
        expect(count('kriat_hatorah_hachnasah'), 1, reason: reason);
        final back = ids.indexOf('kriat_hatorah_hachnasah');
        expect(back, greaterThan(ids.indexOf('uva_letzion')), reason: reason);
        expect(
          back,
          lessThan(ids.indexWhere((i) => i.startsWith('musaf_'))),
          reason: reason,
        );
      }
    }
  });

  test('Sfard: the whole of the Musaf blessing of Rosh Chodesh', () async {
    const flags = ['rosh_chodesh', 'musaf_day', 'musaf_content'];
    const end = 'ויהי החדש הזה סוף וקץ לכל צרותינו תחלה וראש';
    expect(
      await prayer('musaf_sfard', 'sfard', flags),
      contains('לחיים טובים ולשלום למחילת חטא ולסליחת עון $end'),
    );
    expect(
      await prayer('musaf_sfard', 'sfard', [...flags, 'leap_keferat_pashay']),
      contains('למחילת חטא ולסליחת עון ולכפרת פשע $end'),
    );
  });

  test('every nusach asks forgiveness in Musaf of Rosh Chodesh', () async {
    for (final nusach in [
      'ashkenaz',
      'sfard',
      'edot_mizrach',
      'chabad',
    ]) {
      expect(
        await prayer('musaf_$nusach', nusach,
            ['rosh_chodesh', 'musaf_day', 'musaf_content']),
        contains('ולסליחת עון'),
        reason: nusach,
      );
    }
  });

  test('Sfard: Hallel ends in its own wording', () async {
    for (final hallel in ['full_hallel', 'half_hallel']) {
      final sfard = await shacharit('sfard', [hallel]);
      expect(sfard, contains('יהללוך יהוה אלהינו על כל מעשיך'));
      expect(sfard, contains('ויפארו וישוררו וירוממו'));
      final ashkenaz = await shacharit('ashkenaz', [hallel]);
      expect(ashkenaz, contains('יהללוך יהוה אלהינו כל מעשיך'));
      expect(sfard, isNot(contains('יהללוך יהוה אלהינו כל מעשיך')));
    }
  });

  test('Psalm 130 is added in the Ten Days only', () async {
    for (final nusach in ['ashkenaz', 'sfard', 'edot_mizrach', 'chabad']) {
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
      for (final nusach in ['ashkenaz', 'sfard', 'edot_mizrach', 'chabad']) {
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

  group('blessings at home', () {
    /// Fails unless the phrases appear in this order.
    void expectOrder(String text, List<String> phrases, String reason) {
      var from = 0;
      for (final phrase in phrases) {
        final at = text.indexOf(phrase, from);
        expect(at, isNonNegative, reason: '$reason: $phrase');
        from = at + phrase.length;
      }
    }

    const nuscachim = ['ashkenaz', 'sfard', 'edot_mizrach', 'chabad'];

    test('Friday night runs from Shalom Aleichem to the Kiddush', () async {
      for (final nusach in nuscachim) {
        final text = await prayer('kiddush_$nusach', nusach);
        expectOrder(
          text,
          [
            'שלום עליכם מלאכי השרת',
            'אשת חיל מי ימצא',
            'תנו לה מפרי ידיה',
            'אלהים כאפרים וכמנשה',
            'ישימך אלהים כשרה רבקה רחל ולאה',
            'ויכלו השמים',
            'מקדש השבת',
          ],
          nusach,
        );
        final mizrach = nusach == 'edot_mizrach';
        expect(text.contains('בשבתכם לשלום'), mizrach, reason: nusach);
        expect(text.contains('ממלך מלכי המלכים'), !mizrach, reason: nusach);
      }
    });

    test('challah is separated with the wording of the nusach', () async {
      for (final nusach in nuscachim) {
        expectOrder(
          await prayer('hafrashat_challah_$nusach', nusach),
          [
            nusach == 'edot_mizrach'
                ? 'להפריש חלה תרומה'
                : 'להפריש חלה מן העסה',
            'הרי זו חלה',
          ],
          nusach,
        );
      }
    });

    test('lightning comes before thunder, each with its blessing', () async {
      for (final nusach in nuscachim) {
        expectOrder(
          await prayer('lightning_$nusach', nusach),
          [
            'מלך העולם עושה מעשה בראשית',
            'מלך העולם שכחו וגבורתו מלא עולם',
          ],
          nusach,
        );
      }
    });

    test('HaGomel has the answer of the congregation', () async {
      for (final nusach in nuscachim) {
        expectOrder(
          await prayer('hagomel_$nusach', nusach),
          [
            nusach == 'chabad'
                ? 'הגומל לחיבים טובות שגמלני טוב'
                : 'הגומל לחיבים טובות שגמלני כל טוב',
            nusach == 'edot_mizrach' ? 'האל שגמלך כל טוב' : 'מי שגמלך טוב',
            'הוא יגמלך כל טוב סלה',
          ],
          nusach,
        );
      }
    });

    test('Sheva Berachot open with the wine, as under the chuppah', () async {
      for (final nusach in nuscachim) {
        expectOrder(
          await prayer('sheva_brachot_$nusach', nusach),
          [
            'מקדש עמו ישראל על ידי חפה',
            'הרי את מקדשת לי',
            'בורא פרי הגפן',
            'שהכל ברא לכבודו',
            'יוצר האדם',
            'אשר יצר את האדם בצלמו',
            'משמח ציון בבניה',
            'משמח חתן וכלה',
            'אשר ברא ששון ושמחה',
            'עם הכלה',
          ],
          nusach,
        );
      }
    });

    test('Yom Tov night: every festival, Rosh Hashanah and Havdalah', () async {
      for (final nusach in nuscachim) {
        expectOrder(
          await prayer('yom_tov_kiddush_$nusach', nusach),
          [
            'ויכלו השמים',
            'בורא פרי הגפן',
            'אשר בחר בנו מכל עם',
            'חג המצות הזה',
            'חג השבועות הזה',
            'חג הסכות הזה',
            'זמן שמחתנו',
            'מקדש השבת וישראל והזמנים',
            'הזכרון הזה',
            'השבת וישראל ויום הזכרון',
            'בורא מאורי האש',
            'המבדיל בין קדש לקדש',
            'לישב בסכה',
            'שהחינו',
            'ותודיענו',
          ],
          nusach,
        );
      }
    });

    test('what is said only on Shabbat stands in brackets', () async {
      for (final nusach in nuscachim) {
        final segments = await assembler.assemble(
          templateId: 'yom_tov_kiddush_$nusach',
          userContext: UserContext(nusach: nusach),
        );
        for (final id in ['yt_kiddush', 'yt_rosh_hashanah']) {
          final text =
              segments.singleWhere((s) => s.id == id).resolvedText;
          final outside = letters(text.replaceAll(RegExp(r'\([^)]*\)'), ''));
          expect(letters(text), contains('השבת הזה'), reason: '$nusach $id');
          expect(outside, isNot(contains('השבת')), reason: '$nusach $id');
          expect(outside, isNot(contains('שבתות')), reason: '$nusach $id');
        }
      }
    });

    test('Yom Tov day, the sukkah and the eruv', () async {
      for (final nusach in nuscachim) {
        expectOrder(
          await prayer('yom_tov_kiddush_day_$nusach', nusach),
          ['אלה מועדי יהוה', 'בורא פרי הגפן', 'לישב בסכה'],
          nusach,
        );
        expectOrder(
          await prayer('eruv_tavshilin', nusach),
          ['על מצות עירוב', 'בדין ערובא', 'מיומא טבא לשבתא'],
          nusach,
        );
        expect(await prayer('sukkah_blessing', nusach),
            contains('וצונו לישב בסכה'));
      }
    });

    test('no Shehecheyanu on the last nights of Pesach, abroad as well',
        () async {
      const both = 'בליל שביעי של פסח ובחול גם בליל שמיני אין מברכים שהחיינו';
      for (final nusach in nuscachim) {
        expect(await prayer('yom_tov_kiddush_$nusach', nusach), contains(both));
      }
      for (final nusach in ['ashkenaz', 'sfard']) {
        expect(await prayer('candle_lighting_$nusach', nusach), contains(both));
      }
    });
  });

  group('Musaf of Hoshana Rabbah has the Kedushah of Yom Tov', () {
    const words = {
      'ashkenaz': [
        'נעריצך ונקדישך כסוד שיח',
        'קדוש קדוש קדוש',
        'איה מקום כבודו לעמתם ברוך יאמרו',
        'ברוך כבוד יהוה ממקומו',
        'הוא יפן ברחמים ויחן עם המיחדים',
        'שמע ישראל',
        'והוא ישמיענו ברחמיו שנית לעיני כל חי להיות לכם לאלהים',
        'אדיר אדירנו',
        'ובדברי קדשך',
        'ימלך יהוה לעולם',
        'לדור ודור נגיד גדלך',
      ],
      'sfard': [
        'כתר יתנו לך',
        'קדוש קדוש קדוש',
        'איה מקום כבודו להעריצו לעמתם משבחים ואומרים',
        'ברוך כבוד יהוה ממקומו',
        'הוא יפן ברחמיו לעמו ויחן עם המיחדים',
        'שמע ישראל',
        'הוא יושיענו ויגאלנו שנית וישמיענו ברחמיו',
        'הן גאלתי אתכם אחרית כראשית',
        'ובדברי קדשך',
        'ימלך יהוה לעולם',
        'לדור ודור נגיד גדלך',
      ],
    };
    Future<String> musaf(String nusach, int day) => prayer(
          'amidah_musaf',
          nusach,
          [
            'chazarat_hashatz',
            'chol_hamoed',
            'chol_hamoed_sukkot',
            'sukkot_day_$day',
          ],
        );

    for (final MapEntry(key: nusach, value: parts) in words.entries) {
      test(nusach, () async {
        final rabbah = await musaf(nusach, 7);
        var at = -1;
        for (final part in parts) {
          expect(rabbah.indexOf(part), greaterThan(at), reason: part);
          at = rabbah.indexOf(part);
        }
        for (final once in ['קדוש קדוש קדוש', 'לעמתם', 'ימלך יהוה לעולם']) {
          expect(once.allMatches(rabbah), hasLength(1), reason: once);
        }

        final cholHamoed = await musaf(nusach, 6);
        expect(cholHamoed, isNot(contains('שמע ישראל')));
        expect(cholHamoed, isNot(contains('נעריצך')));
        expect('לעמתם'.allMatches(cholHamoed), hasLength(1));
      });
    }

    test('edot_mizrach says that of Chol HaMoed', () async {
      expect(
        await musaf('edot_mizrach', 7),
        isNot(contains('שמע ישראל')),
      );
    });
  });
}
