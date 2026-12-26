import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/data/datasources/local/prayer_local_datasource.dart';
import 'package:siddur_am_israel_chai/data/repositories/prayer_repository_impl.dart';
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
}
