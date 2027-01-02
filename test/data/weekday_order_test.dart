import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/data/datasources/local/prayer_local_datasource.dart';
import 'package:siddur_am_israel_chai/data/repositories/prayer_repository_impl.dart';
import 'package:siddur_am_israel_chai/domain/entities/assembled_segment.dart';
import 'package:siddur_am_israel_chai/domain/entities/user_context.dart';
import 'package:siddur_am_israel_chai/domain/services/prayer_assembler.dart';

/// What is said when, and in which order, on weekdays. The order of Edot
/// HaMizrach was checked against three siddurim of that nusach.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final assembler = PrayerAssembler(
    PrayerRepositoryImpl(PrayerLocalDatasource()),
  );

  Future<List<AssembledSegment>> say(
    String template,
    String nusach,
    List<String> flags,
  ) => assembler.assemble(
    templateId: template,
    userContext: UserContext(nusach: nusach, activeFlags: [...flags]),
  );

  List<String> ids(List<AssembledSegment> prayer) => [
    for (final s in prayer) s.id,
  ];

  String letters(List<AssembledSegment> prayer) =>
      [for (final s in prayer) s.resolvedText]
          .join(' ')
          .replaceAll('־', ' ')
          .replaceAll(RegExp(r'[^א-ת\s]'), '')
          .replaceAll(RegExp(r'\s+'), ' ');

  /// Expects [phrases] in [text], one after the other.
  void expectInOrder(String text, List<String> phrases) {
    var from = 0;
    for (final phrase in phrases) {
      final at = text.indexOf(phrase, from);
      expect(at, isNonNegative, reason: '$phrase after position $from');
      from = at + phrase.length;
    }
  }

  const all = ['ashkenaz', 'sfard', 'edot_mizrach', 'chabad'];
  const morning = 'service_shacharit';

  // Shulchan Aruch, Orach Chaim 57.
  test('Barechu comes before Yotzer Or on every day, in a minyan', () async {
    for (final nusach in all) {
      for (final day in [
        <String>[],
        ['monday_thursday', 'kriat_hatorah', 'kriat_hatorah_mon_thu'],
        ['rosh_chodesh', 'skip_tachanun', 'kriat_hatorah', 'musaf_content'],
      ]) {
        final order = ids(
          await say('shacharit_$nusach', nusach, [morning, ...day]),
        );
        expect(
          order.indexOf('barchu'),
          order.indexOf('yotzer_or') - 1,
          reason: '$nusach $day',
        );
      }
    }
  });

  // Shulchan Aruch, Orach Chaim 134:1.
  test('the long supplications belong to Shacharit only', () async {
    const long = {
      'vehu_rachum',
      'tachanun_monday_thursday_addition',
      'tachanun_em_selichot_monday_thursday',
    };
    for (final nusach in all) {
      final shacharit = ids(
        await say('shacharit_$nusach', nusach, [morning, 'monday_thursday']),
      );
      final mincha = ids(
        await say('mincha', nusach, ['service_mincha', 'monday_thursday']),
      );
      expect(shacharit.toSet().intersection(long), isNotEmpty, reason: nusach);
      expect(mincha.toSet().intersection(long), isEmpty, reason: nusach);
      expect(mincha, contains('tachanun_header'), reason: nusach);
    }
  });

  test('after the Psalm of the day, the verse is that of Psalm 106', () async {
    for (final nusach in ['sfard', 'edot_mizrach', 'chabad']) {
      final text = letters(
        await say('shacharit_$nusach', nusach, [morning, 'day_tuesday']),
      );
      // Hodu has the wording of Chronicles, so only what follows the Psalm
      // counts.
      final after = text.substring(text.indexOf('היום יום שלישי'));
      expect(
        after.substring(after.indexOf('הושיענו')),
        startsWith('הושיענו יהוה אלהינו וקבצנו מן הגוים'),
        reason: nusach,
      );
    }
  });

  test('everyone sees the whole prayer, also what needs ten', () async {
    for (final nusach in all) {
      final prayer = ids(
        await say('shacharit_$nusach', nusach, [
          morning,
          'monday_thursday',
          'kriat_hatorah',
        ]),
      );
      expect(
        prayer.toSet(),
        containsAll([
          'barchu',
          'chatzi_kaddish_header',
          'kaddish_titkabal_header',
          'kriat_hatorah_hotzaah',
        ]),
        reason: nusach,
      );
    }
  });

  // Yalkut Yosef, Orach Chaim 131: one who prays alone confesses, and reads
  // the thirteen attributes with their cantillation. Chabad leaves them out, so
  // there the note is absent.
  test('the confession stands for everyone, with a note beside the '
      'thirteen attributes', () async {
    for (final nusach in all) {
      final prayer = await say('tachanun_$nusach', nusach, [
        morning,
        'monday_thursday',
      ]);
      expect(letters(prayer), contains('אשמנו בגדנו'), reason: nusach);
      final text = [for (final s in prayer) s.resolvedText].join('\n');
      const note = '<rubric>יחיד קורא בטעמים</rubric>';
      final attributes = RegExp('וַיַּעֲבֹ[\u0591-\u05AF]?ר').allMatches(text);
      expect(attributes, isNotEmpty, reason: nusach);
      for (final m in attributes) {
        final before = text.substring(0, m.start).trimRight();
        expect(before.endsWith(note), nusach != 'chabad', reason: nusach);
        expect(
          text.substring(m.start, m.start + 60),
          contains(RegExp('[\u0591-\u05AF]')),
          reason: '$nusach: cantillation',
        );
      }
    }
  });

  group('Edot HaMizrach', () {
    const nusach = 'edot_mizrach';

    // Yechaveh Daat 5:8.
    test('the blessing of the heretics ends with זדים', () async {
      final text = letters(await say('amidah', nusach, [morning]));
      expect(text, contains('שובר אויבים ומכניע זדים'));
    });

    test('the confession of Monday and Thursday', () async {
      final monday = letters(
        await say('tachanun_edot_mizrach', nusach, [
          morning,
          'monday_thursday',
        ]),
      );
      expectInOrder(monday, [
        'כי אמת עשית ואנחנו הרשענו',
        'מה נאמר לפניך יושב מרום',
        'יהי רצון מלפניך יהוה אלהינו ואלהי אבותינו שתמחל לנו',
        'השיבנו יהוה אליך',
        'אל ארך אפים אתה ובעל הרחמים',
        'לדוד אליך יהוה נפשי אשא',
      ]);
      expect('מה נאמר לפניך'.allMatches(monday), hasLength(1));

      for (final flags in [
        [morning],
        ['service_mincha', 'monday_thursday'],
      ]) {
        final text = letters(await say('tachanun_edot_mizrach', nusach, flags));
        expect(text, isNot(contains('מה נאמר לפניך')), reason: '$flags');
        expect(text, contains('ואנחנו הרשענו אל ארך אפים'), reason: '$flags');
      }
    });

    test('at Mincha, תכון תפלתי joins Ashrei to the Kaddish', () async {
      final order = ids(await say('mincha', nusach, ['service_mincha']));
      final at = order.indexOf('tikon_tefilati');
      expect(order[at - 1], 'ashrei');
      expect(order[at + 1], 'chatzi_kaddish_header');
      for (final other in ['ashkenaz', 'sfard', 'chabad']) {
        expect(
          ids(await say('mincha', other, ['service_mincha'])),
          isNot(contains('tikon_tefilati')),
        );
      }
    });

    test('at Mincha, a Psalm follows the Kaddish, also on days without '
        'Tachanun', () async {
      for (final (flags, psalm) in [
        (<String>[], 'mincha_em_lamenatzeach'),
        (['rosh_chodesh'], 'mincha_em_lamenatzeach'),
        (['chanukah'], 'mincha_em_lamenatzeach'),
        (['purim'], 'mincha_em_lamenatzeach'),
        (['erev_shabbat'], 'mincha_em_hashem_malach'),
        (['erev_shabbat', 'rosh_chodesh'], 'mincha_em_hashem_malach'),
      ]) {
        final order = ids(
          await say('mincha', nusach, [
            'service_mincha',
            if (flags.isNotEmpty) ...['skip_tachanun', 'skip_lamenatzeach'],
            ...flags,
          ]),
        );
        final at = order.indexWhere((id) => id.startsWith('mincha_em_'));
        expect(at, isNonNegative, reason: '$flags');
        expect(order[at], psalm, reason: '$flags');
        expect(order[at - 1], 'kaddish_closing', reason: '$flags');
        expect(order[at + 1], 'kaddish_yatom_header', reason: '$flags');
      }
    });

    test('at Arvit, יהי שם follows the Amidah every night', () async {
      for (final flags in [
        <String>[],
        ['skip_tachanun'],
        ['motzaei_shabbat'],
      ]) {
        final order = ids(await say('maariv_edot_mizrach', nusach, flags));
        expect(order.where((id) => id == 'yehi_shem'), hasLength(1));
        expect(
          order.indexOf('yehi_shem'),
          order.indexOf('amidah_conclusion') + 1,
          reason: '$flags',
        );
      }
    });

    test('taking out the Torah on a day without Tachanun', () async {
      const verse = 'יהי יהוה אלהינו עמנו כאשר היה עם אבותינו';
      const torah = ['kriat_hatorah', 'monday_thursday'];
      final without = letters(
        await say('shacharit_edot_mizrach', nusach, [
          morning,
          'skip_tachanun',
          ...torah,
        ]),
      );
      expectInOrder(without, [verse, 'ברוך המקום שנתן תורה']);
      expect(without, isNot(contains('אל באפך תוכיחנו')));

      final usual = letters(
        await say('shacharit_edot_mizrach', nusach, [morning, ...torah]),
      );
      expect(usual, isNot(contains(verse)));
      expectInOrder(usual, ['אל באפך תוכיחנו', 'ברוך המקום שנתן תורה']);
    });
  });
}
