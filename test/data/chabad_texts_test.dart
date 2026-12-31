import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/data/datasources/local/prayer_local_datasource.dart';
import 'package:siddur_am_israel_chai/data/datasources/local/sukkot_korbanot_datasource.dart';
import 'package:siddur_am_israel_chai/data/repositories/prayer_repository_impl.dart';
import 'package:siddur_am_israel_chai/data/repositories/sukkot_korbanot_repository_impl.dart';
import 'package:siddur_am_israel_chai/domain/entities/user_context.dart';
import 'package:siddur_am_israel_chai/domain/services/prayer_assembler.dart';

/// Nusach Chabad: the wording and the order of the Siddur Chabad for weekdays
/// (Hebrew Wikisource, after Siddur Torah Or). Compared by letters only.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final assembler = PrayerAssembler(
    PrayerRepositoryImpl(PrayerLocalDatasource()),
  );

  String letters(String text) => text
      .replaceAll('־', ' ')
      .replaceAll(RegExp('[^א-ת \n]'), '')
      .replaceAll(RegExp(r'\s+'), ' ');

  Future<List<(String, String)>> segments(
    String template, [
    List<String> flags = const [],
  ]) async {
    final out = await assembler.assemble(
      templateId: template,
      userContext: UserContext(
        nusach: 'chabad',
        gender: flags.contains('gender_female') ? Gender.female : Gender.male,
        activeFlags: flags,
      ),
    );
    return [for (final s in out) (s.id, letters(s.resolvedText))];
  }

  Future<String> text(String template, [List<String> flags = const []]) async =>
      (await segments(template, flags)).map((s) => s.$2).join(' ');

  Future<List<String>> ids(String template, List<String> flags) async =>
      [for (final s in await segments(template, flags)) s.$1];

  test('the wording that is only in Chabad', () async {
    final amidah = await text('amidah', ['service_shacharit']);
    for (final phrase in [
      'גומל חסדים טובים קונה הכל',
      'מחול לנו מלכנו כי פשענו',
      'וכל המינים וכל הזדים כרגע יאבדו וכל איבי עמך מהרה יכרתו',
      'וכסא דוד עבדך מהרה בתוכה תכין ובנה אותה',
      'שמע קולנו יהוה אלהינו אב הרחמן רחם עלינו',
      'והשב העבודה לדביר ביתך',
      'המרחם כי לא תמו חסדיך',
      'וטוב בעיניך לברך את עמך ישראל',
      'יהיו כמץ לפני רוח ומלאך יהוה דוחה',
    ]) {
      expect(amidah, contains(phrase));
    }
    expect(amidah, isNot(contains('כי אל מלך גדול וקדוש אתה')));
    expect(amidah, isNot(contains('ומצפים לישועה')));

    final morning = await text('shacharit_chabad', ['service_shacharit']);
    for (final phrase in [
      'הריני מקבל עלי מצות עשה של ואהבת לרעך כמוך',
      'וצונו על דברי תורה',
      'הנותן לשכוי בינה',
      'והביאנו לשלום מארבע כנפות',
      'קוה אל יהוה',
      'להבל ולריק ואנחנו כורעים',
      'אל תירא מפחד פתאם',
      'אך צדיקים יודו לשמך',
    ]) {
      expect(morning, contains(phrase));
    }
    expect(morning, isNot(contains('יגדל אלהים חי')));
    expect(morning, isNot(contains('אור חדש על ציון')));
  });

  test('אמת is said once after the Shema', () async {
    for (final service in ['shacharit_chabad', 'maariv_chabad']) {
      expect(await text(service), isNot(contains('אמת אמת')));
    }
  });

  test('Tachanun: the confession, Psalm 25 and Avinu Malkeinu', () async {
    final weekday = await ids('tachanun_chabad', ['service_shacharit']);
    expect(weekday, [
      'tachanun_header',
      'vidui_intro',
      'ashamnu',
      'sarnu',
      'tachanun_ledavid',
      'tachanun_vaanachnu',
    ]);
    final monday = await ids('tachanun_chabad', [
      'service_shacharit',
      'monday_thursday',
      'with_minyan',
    ]);
    expect(monday, containsAllInOrder([
      'yud_gimel_midot',
      'tachanun_ledavid',
      'vehu_rachum',
      'shomer_yisrael',
      'tachanun_vaanachnu',
    ]));
    expect(
      await ids('tachanun_chabad', ['service_mincha', 'monday_thursday']),
      isNot(contains('vehu_rachum')),
    );
  });

  test('on Rosh Chodesh the scroll goes back before Musaf', () async {
    final all = await ids('shacharit_chabad', [
      'service_shacharit',
      'with_minyan',
      'rosh_chodesh',
      'skip_tachanun',
      'skip_lamenatzeach',
      'half_hallel',
      'hallel_with_musaf',
      'musaf_content',
      'kriat_hatorah',
      'kriat_hatorah_rc',
      'day_monday',
    ]);
    expect(all, containsAllInOrder([
      'hallel_half',
      'shir_shel_yom_monday',
      'barchi_nafshi',
      'kriat_hatorah_hotzaah',
      'uva_letzion',
      'kriat_hatorah_hachnasah',
      'amidah_musaf_intermediate_rc',
      'ein_keloheinu',
    ]));
    expect(all.where((id) => id == 'shir_shel_yom_monday'), hasLength(1));
    expect(all, isNot(contains('tefila_ledavid_ps86')));
  });

  test('what is not said without Tachanun', () async {
    final said = await ids('shacharit_chabad', ['day_sunday']);
    final skipped = await ids('shacharit_chabad',
        ['day_sunday', 'skip_tachanun', 'skip_lamenatzeach']);
    for (final id in [
      'akeidah_yehi_ratzon',
      'tachanun_ledavid',
      'lamenatzeach',
      'tefila_ledavid_ps86',
    ]) {
      expect(said, contains(id));
      expect(skipped, isNot(contains(id)));
    }
  });

  test('from Elul, לדוד ה׳ אורי is said at Shacharit and Mincha', () async {
    const season = ['ladavid_season'];
    expect(await ids('shacharit_chabad', season), contains('ladavid'));
    expect(await ids('mincha', season),
        containsAllInOrder(['ladavid', 'aleinu']));
    expect(await ids('maariv_chabad', season), isNot(contains('ladavid')));
  });

  test('at home: candles, HaGomel, Kiddush and Havdalah', () async {
    final candles = await text('candle_lighting_chabad');
    expect(candles, contains('נר של שבת קדש'));
    expect(candles, contains('נר של יום הזכרון'));
    final hagomel = await text('hagomel_chabad');
    expect(hagomel, contains('שגמלני טוב'));
    expect(hagomel, contains('מי שגמלך טוב הוא יגמלך כל טוב סלה'));

    final night = await text('kiddush_chabad');
    expect(night, contains('זכרון למעשה בראשית תחלה למקראי קדש'));
    expect(night, isNot(contains('ויהי ערב')));
    expect(night.indexOf('אתקינו'), lessThan(night.indexOf('יום הששי')));
    final day = await text('kiddush_day_chabad');
    var from = -1;
    for (final part in [
      'מזמור לדוד',
      'אתקינו סעודתא',
      'ושמרו בני ישראל',
      'אם תשיב',
      'זכור את יום השבת',
      'על כן ברך',
      'סברי מרנן',
    ]) {
      final at = day.indexOf(part);
      expect(at, greaterThan(from), reason: part);
      from = at;
    }
    for (final t in [night, day, await text('havdalah_chabad')]) {
      expect(t, contains('סברי מרנן ברוך אתה'));
      expect(t, isNot(contains('מרנן ורב')));
    }
  });

  test('women: as printed, with a note on שעשני כרצונו', () async {
    final women = await segments('shacharit_chabad', ['gender_female']);
    final said = {for (final s in women) s.$1: s.$2};
    expect(said['shelo_asani_goy'], endsWith('שלא עשני גוי'));
    expect(said['shelo_asani_eved'], endsWith('שלא עשני עבד'));
    expect(said, isNot(contains('sheasani_kirtzono')));
    expect(said, isNot(contains('shelo_asani_ishah')));
    expect(said['sheasani_kirtzono_note'], contains('מסורת משפחתן'));
    expect(await ids('shacharit_chabad', ['gender_male']),
        isNot(contains('sheasani_kirtzono_note')));
  });

  test('Kiddush of the festivals', () async {
    final kiddush = await text('yom_tov_kiddush_chabad');
    for (final festival in [
      'חג המצות הזה ואת יום טוב מקרא קדש הזה זמן חרותנו',
      'חג השבועות הזה ואת יום טוב מקרא קדש הזה זמן מתן תורתנו',
      'חג הסכות הזה ואת יום טוב מקרא קדש הזה זמן שמחתנו',
    ]) {
      expect(kiddush, contains(festival));
    }
    expect(kiddush, isNot(contains('מרנן ורבותי')));
  });

  test('שהחיינו is said with לִזמן', () async {
    for (final template in ['yom_tov_kiddush_chabad', 'candle_lighting_chabad']) {
      final all = await assembler.assemble(
        templateId: template,
        userContext: const UserContext(nusach: 'chabad'),
      );
      final said = [for (final s in all) s.resolvedText].join();
      expect(said, contains('לִזְמַן הַזֶּה'));
      expect(said, isNot(contains('לַזְּמַן')));
    }
  });

  test('Kiddush of Rosh Hashanah', () async {
    expect(await text('yom_tov_kiddush_chabad'),
        contains('את יום הזכרון הזה את יום טוב מקרא קדש הזה יום זכרון תרועה'));
  });

  test('Hoshanot follow the day of the festival, not of the week', () async {
    const openings = {
      2: 'אבן שתיה',
      3: 'אם אני חומה',
      4: 'אדון המושיע',
      5: 'אדם ובהמה',
      6: 'אדמה מארר',
    };
    Future<String> hoshanot(int day, [List<String> more = const []]) async {
      final all = await segments('shacharit_acharei_amidah_chabad',
          ['with_minyan', 'hoshanot_day', 'sukkot_day_$day', ...more]);
      return all.singleWhere((s) => s.$1.startsWith('hoshanot')).$2
          .replaceAll('אום אני', 'אם אני');
    }

    for (final MapEntry(key: day, value: opening) in openings.entries) {
      final text = await hoshanot(day, ['day_monday']);
      expect(text, contains(opening));
      for (final other in openings.values.where((o) => o != opening)) {
        expect(text, isNot(contains(other)), reason: 'day $day');
      }
    }
    // What was left out on Shabbat is said on Sunday, before that of the day.
    final sunday = await hoshanot(5, ['day_sunday']);
    expect(sunday.indexOf('אדון המושיע'), greaterThan(0));
    expect(
      sunday.indexOf('אדון המושיע'),
      lessThan(sunday.indexOf('אדם ובהמה')),
    );
    final rabbah = await hoshanot(7);
    for (final opening in ['למען אמתך', ...openings.values, 'למען איתן']) {
      expect(rabbah, contains(opening));
    }
  });

  test('Nachem and Musaf of a leap year', () async {
    expect(await text('amidah', ['service_mincha', 'tisha_beav', 'tisha_beav_mincha']),
        contains('עובדי פסילים'));
    const musaf = ['rosh_chodesh', 'musaf_content', 'musaf_day'];
    expect(await text('musaf_chabad', musaf), isNot(contains('ולכפרת פשע')));
    expect(
      await text('musaf_chabad', [...musaf, 'leap_keferat_pashay']),
      contains('ולסליחת עון ולכפרת פשע כי בעמך'),
    );
  });

  test('Birkat HaMazon', () async {
    final bentching = await text('birkat_hamazon_chabad');
    for (final phrase in [
      'הוא נותן לחם לכל בשר',
      'כי הוא אל זן ומפרנס לכל',
      'רחם יהוה אלהינו על ישראל עמך',
      'ישבור עול גלות מעל צוארנו',
      'ממרום ילמדו עליו ועלינו זכות',
      'והיה יהוה מבטחו',
    ]) {
      expect(bentching, contains(phrase));
    }
    expect(bentching, isNot(contains('נער הייתי')));
    expect(
      await text('birkat_hamazon_chabad', ['zimmun_active', 'zimmun_ten']),
      contains('הב לן ונבריך'),
    );
  });

  test('בעשרת ימי תשובה the Kaddish ends with השלום', () async {
    expect(await text('kaddish_yatom', ['aseret_yemei_teshuva']),
        allOf(contains('עושה השלום במרומיו'), isNot(contains('לעלא ולעלא'))));
    expect(await text('kaddish_yatom'), contains('עושה שלום במרומיו'));
  });

  group('Selichot of the fasts, inside Tachanun', () {
    const inMinyan = ['service_shacharit', 'with_minyan', 'fast_day'];

    test('come after Psalm 25, or after והוא רחום, and before Avinu Malkeinu',
        () async {
      for (final (fast, piyut) in [
        ('fast_10_tevet', 'selichot_10_tevet_1'),
        ('fast_esther', 'selichot_esther_1'),
        ('fast_17_tammuz', 'selichot_17_tammuz_1'),
        ('fast_gedalia', 'selichot_gedalia_2'),
      ]) {
        final said = await ids('tachanun_chabad',
            [...inMinyan, fast, 'avinu_malkeinu', 'monday_thursday']);
        expect(
            said,
            containsAllInOrder([
              'tachanun_ledavid',
              'vehu_rachum',
              'selichot_header',
              piyut,
              'selichot_shared_7',
              'avinu_malkeinu',
              'tachanun_vaanachnu',
            ]),
            reason: fast);
        expect(said, isNot(contains('shomer_yisrael')), reason: fast);
        // The confession was already said in Tachanun.
        expect(said.where((id) => id == 'ashamnu'), hasLength(1), reason: fast);
        expect(await ids('tachanun_chabad', ['service_mincha', ...inMinyan, fast]
              ..remove('service_shacharit')),
            isNot(contains('selichot_header')));
      }
    });

    test('in the wording of Siddur Torah Or', () async {
      final tevet = await text('selichot_10_tevet_chabad');
      for (final phrase in [
        'סררתי פשעתי גלה לי טובו',
        'מלך מלא רחמים',
        'חמתו כאש בער',
        'כמו שהודעת לענו מקדם',
        'ופקדנו בישועתך',
        'צדיק וישר עננו עננו קרוב לקוראיו עננו עננו קשה לכעוס',
        'רחמנא דעני לתבירי לבא ענינא',
      ]) {
        expect(tevet, contains(phrase));
      }
      final esther = await text('selichot_esther_chabad');
      expect(esther, contains('השיבנו למנוחתך כי ידך לא תקצר'));
      expect(esther, contains('קדושים מלאכי שלום מר יבכיון'));
      final tammuz = await text('selichot_17_tammuz_chabad');
      expect(tammuz, contains('נהפך מחולנו לאבל וקינות'));
      expect(tammuz, contains('שמחני והעלני ומחדק לקוט שושן'));
    });
  });

  test('Hoshana Rabbah to the end, and the beating of the aravah', () async {
    const day = ['sukkot_day_7', 'hoshanot_day', 'with_minyan', 'full_hallel',
      'hallel_with_musaf', 'musaf_content'];
    final all = await segments('shacharit_acharei_amidah_chabad', day);
    final hoshanot =
        all.singleWhere((s) => s.$1 == 'hoshanot_hoshana_rabba').$2;
    var at = 0;
    for (final phrase in [
      'למען איתן',
      'כהושעת אלים',
      'תתננו לשם ולתהלה תשיתנו אל החבל',
      'אנא אזון חין',
      'אל נא תעינו כשה אובד',
      'למען תמים בדורותיו',
      'תענה אמונים',
      'אז כעיני עבדים',
      'שערי שמים פתח',
      'קול מבשר מבשר ואומר אומץ ישעך בא',
      'הושיעה את עמך',
    ]) {
      final next = hoshanot.indexOf(phrase, at);
      expect(next, greaterThanOrEqualTo(0), reason: phrase);
      at = next;
    }
    final order = [for (final s in all) s.$1];
    expect(order.indexOf('chibut_aravah'),
        greaterThan(order.indexOf('hoshanot_hoshana_rabba')));
    expect(all.singleWhere((s) => s.$1 == 'chibut_aravah').$2,
        contains('חמשה גבורות ממתקות'));
    expect(
        await ids('shacharit_acharei_amidah_chabad',
            [...day.skip(1), 'sukkot_day_6']),
        isNot(contains('chibut_aravah')));
  });

  test('Tikkun Chatzot in the order of Siddur Torah Or', () async {
    expect(
        await ids('tikkun_chatzot_chabad',
            ['tikkun_rachel', 'tikkun_leah', 'tikkun_vidui']),
        [
          'tc_intro',
          'tc_rachel_header',
          'tc_ashes',
          'tc_psalm_137',
          'tc_psalm_79',
          'tc_eicha',
          'tc_habet',
          'tc_hitnaari',
          'tc_chomotayich',
          'tc_atah_takum',
          'tc_leah_header',
          'tc_seu_shearim',
          'tc_psalm_42',
          'tc_psalm_43',
          'tc_psalm_20',
          'tc_psalm_24',
          'tc_psalm_67',
          'tc_psalm_111',
          'tc_noa_tanua',
          'tc_psalm_51',
          'tc_ad_ana',
        ]);
    // Without Tachanun, neither Psalm 20 nor Psalm 51.
    final leah = await ids('tikkun_chatzot_chabad', ['tikkun_leah']);
    expect(leah, isNot(contains('tc_psalm_20')));
    expect(leah, isNot(contains('tc_psalm_51')));
    expect(leah, isNot(contains('tc_ashes')));
  });

  test('Hallel as in Siddur Torah Or', () async {
    Future<String> hallel(String nusach, List<String> flags) async {
      final out = await assembler.assemble(
        templateId: 'shacharit_acharei_amidah_$nusach',
        userContext: UserContext(nusach: nusach, activeFlags: flags),
      );
      return letters(out
          .where((s) => s.id.startsWith('hallel'))
          .map((s) => s.resolvedText)
          .join(' '));
    }

    const half = ['half_hallel', 'rosh_chodesh', 'with_minyan'];
    const full = ['full_hallel', 'chanukah', 'with_minyan'];
    for (final flags in [half, full]) {
      final text = await hallel('chabad', flags);
      expect('יהללוך'.allMatches(text), hasLength(1));
      expect(text, contains('יהללוך יהוה אלהינו על כל מעשיך וחסידיך'));
      expect(
        await hallel('ashkenaz', flags),
        contains('יהללוך יהוה אלהינו כל מעשיך'),
      );
    }
    expect(await hallel('chabad', half), contains('לבדו מברך'));
    expect(await hallel('chabad', full), isNot(contains('לבדו מברך')));
    expect(await hallel('ashkenaz', half), isNot(contains('לבדו מברך')));
    expect(
      await hallel('chabad', half),
      contains('אומרים ג פעמים ואברהם זקן בא בימים'),
    );
  });

  test('Musaf of Hoshana Rabbah has the long Kedushah', () async {
    Future<String> kedushah(int day) async => (await segments('amidah_musaf', [
          'with_minyan',
          'chazarat_hashatz',
          'chol_hamoed',
          'chol_hamoed_sukkot',
          'sukkot_day_$day',
        ]))
            .singleWhere((s) => s.$1 == 'kedushah_musaf')
            .$2;

    final rabbah = await kedushah(7);
    var at = -1;
    for (final words in [
      'כתר יתנו לך',
      'משרתיו שואלים זה לזה',
      'ברוך כבוד יהוה ממקומו',
      'ממקומו הוא יפן',
      'שמע ישראל',
      'הוא יושיענו ויגאלנו שנית',
      'הן גאלתי אתכם',
      'ובדברי קדשך',
      'ימלך יהוה לעולם',
    ]) {
      expect(rabbah.indexOf(words), greaterThan(at), reason: words);
      at = rabbah.indexOf(words);
    }
    expect('לעמתם'.allMatches(rabbah), hasLength(1));

    final cholHamoed = await kedushah(6);
    expect(cholHamoed, isNot(contains('שמע ישראל')));
    expect('לעמתם'.allMatches(cholHamoed), hasLength(1));
  });

  test('Musaf of Sukkot abroad: ומנחתם after each of the two days', () async {
    final withKorbanot = PrayerAssembler(
      PrayerRepositoryImpl(PrayerLocalDatasource()),
      sukkotRepository: SukkotKorbanotRepositoryImpl(
        SukkotKorbanotDatasource(),
      ),
    );
    Future<String> musaf(int day, {required bool israel}) async {
      final out = await withKorbanot.assemble(
        templateId: 'amidah_musaf',
        userContext: UserContext(
          nusach: 'chabad',
          isInIsrael: israel,
          sukkotDay: day,
          activeFlags: [
            'chol_hamoed',
            'chol_hamoed_sukkot',
            'sukkot_day_$day',
            israel ? 'in_israel' : 'not_in_israel',
          ],
        ),
      );
      final text = out
          .singleWhere(
              (s) => s.id == 'amidah_musaf_intermediate_chm_sukkot')
          .resolvedText;
      expect(text, isNot(contains('{{')));
      return letters(text);
    }

    const days = {
      2: 'השני',
      3: 'השלישי',
      4: 'הרביעי',
      5: 'החמישי',
      6: 'הששי',
      7: 'השביעי',
    };
    for (var day = 3; day <= 7; day++) {
      final abroad = await musaf(day, israel: false);
      expect('ומנחתם'.allMatches(abroad), hasLength(2), reason: 'day $day');
      final first = abroad.indexOf('וביום ${days[day - 1]}');
      final minchah = abroad.indexOf('ומנחתם');
      final second = abroad.indexOf('וביום ${days[day]}');
      expect(first, greaterThan(0));
      expect(minchah, greaterThan(first));
      expect(second, greaterThan(minchah));
      expect('אילם שנים'.allMatches(abroad), hasLength(2));

      final israel = await musaf(day, israel: true);
      expect('ומנחתם'.allMatches(israel), hasLength(1));
      expect(israel, isNot(contains('וביום ${days[day - 1]}')));
      expect(israel, contains('וביום ${days[day]}'));
    }
  });
}
