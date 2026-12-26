import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/data/datasources/local/prayer_local_datasource.dart';
import 'package:siddur_am_israel_chai/data/repositories/prayer_repository_impl.dart';
import 'package:siddur_am_israel_chai/domain/entities/assembled_segment.dart';
import 'package:siddur_am_israel_chai/domain/entities/user_context.dart';
import 'package:siddur_am_israel_chai/domain/services/prayer_assembler.dart';
import 'package:siddur_am_israel_chai/presentation/constants/prayer_sections.dart';
import 'package:siddur_am_israel_chai/presentation/constants/segment_labels.dart';

const _nuschaot = ['ashkenaz', 'sfard', 'edot_mizrach', 'chabad'];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final assembler =
      PrayerAssembler(PrayerRepositoryImpl(PrayerLocalDatasource()));

  Future<List<AssembledSegment>> segments(String prayer, String nusach) =>
      assembler.assemble(
        templateId: prayer == 'eicha' ? prayer : '${prayer}_$nusach',
        userContext: UserContext(nusach: nusach, activeFlags: const []),
      );

  /// What is said, by its letters, without instructions.
  Future<String> said(String prayer, String nusach) async => [
        for (final s in await segments(prayer, nusach)) s.resolvedText,
      ]
          .join(' ')
          .replaceAll(RegExp('<(rubric|label)>.*?</\\1>', dotAll: true), ' ')
          .replaceAll(RegExp('[־\n]'), ' ')
          .replaceAll(RegExp('[^א-ת ]'), '')
          .replaceAll(RegExp(' +'), ' ');

  int blessings(String text) => 'ברוך אתה יהוה'.allMatches(text).length;

  test('Chanukah has three blessings, in the words of each nusach', () async {
    for (final n in _nuschaot) {
      final text = await said('chanukah_candles', n);
      expect(blessings(text), 3, reason: n);
      expect(text, contains('וצונו להדליק נר חנכה'), reason: n);
      expect(text.contains('מעוז צור'), n != 'chabad', reason: n);
    }
    expect(await said('chanukah_candles', 'edot_mizrach'),
        contains('הנרות הללו אנחנו מדליקין'));
    expect(await said('chanukah_candles', 'ashkenaz'),
        contains('הנרות הללו שאנו מדליקין'));
  });

  test('the trees have one blessing, and in Edot HaMizrach an order', () async {
    for (final n in _nuschaot) {
      final text = await said('birkat_ilanot', n);
      expect(blessings(text), 1, reason: n);
      expect(text, contains('בעולמו כלום'), reason: n);
      expect(text.contains('לשם יחוד'), n == 'edot_mizrach', reason: n);
    }
  });

  test('chametz: one blessing, a declaration by night and one by day',
      () async {
    for (final n in _nuschaot) {
      final text = await said('chametz', n);
      expect(blessings(text), 1, reason: n);
      expect('כל חמירא'.allMatches(text).length, 2, reason: n);
      // By night only what was not seen; by day all of it.
      expect(text.indexOf('דלא חמתיה'), lessThan(text.indexOf('דחזתיה')),
          reason: n);
    }
  });

  test('the brit has its blessings in the order of the nusach', () async {
    for (final n in _nuschaot) {
      final text = await said('brit_milah', n);
      final milah = text.indexOf('וצונו על המילה');
      final entry = text.indexOf('להכניסו בבריתו של אברהם אבינו', 0);
      final blessing = text.indexOf('וצונו להכניסו');
      expect([milah, entry, blessing], everyElement(greaterThan(0)));
      expect(blessing < milah, n == 'edot_mizrach', reason: n);
      expect(text.contains('עצי בשמים'), n == 'edot_mizrach', reason: n);
      expect(text, contains('כורת הברית'), reason: n);
      // Said by the father everywhere in Edot HaMizrach; a custom of Eretz
      // Yisrael in Ashkenaz and Sfard.
      expect(text.contains('שהחינו'), n != 'chabad' && n != 'edot_mizrach');
      expect(text.contains('שהחיינו'), n == 'edot_mizrach');
    }
  });

  test('Eicha has every verse, numbered, and repeats the last but one',
      () async {
    final chapters = await segments('eicha', 'sfard');
    final verses = [
      for (final c in chapters)
        '<label>'.allMatches(c.resolvedText).length,
    ];
    expect(verses, [22, 22, 66, 22, 22]);
    expect('השיבנו יהוה אליך'.allMatches(await said('eicha', 'sfard')).length,
        2);
    expect(chapters.map((c) => segmentLabel(c.id)).first, 'איכה פרק א');
  });

  test('Kinot: by the order of each community, each found by its name',
      () async {
    for (final n in _nuschaot) {
      final isMizrach = n == 'edot_mizrach';
      for (final (prayer, count) in [
        ('kinot_night', isMizrach ? 16 : 5),
        ('kinot_day', isMizrach ? 41 : 40),
      ]) {
        final all = [
          for (final s in await segments(prayer, n))
            if (s.id.startsWith('kinah_')) s,
        ];
        expect(all.length, count, reason: '$prayer $n');
        for (final s in all) {
          expect(findPrayerSection(s.id, 0, {})?.label, isNotEmpty);
          expect(segmentLabel(s.id), isNot(s.id));
          // Verse keeps its rows, without a space before them.
          expect(s.resolvedText, contains('\n'));
          expect(s.resolvedText, isNot(contains('\n ')));
        }
      }
    }
    expect(await said('kinot_day', 'ashkenaz'), contains('אלי ציון ועריה'));
    expect(await said('kinot_night', 'edot_mizrach'), contains('למי אבכה'));
  });

  test('no traces of the sources are left', () {
    final files = [
      for (final dir in ['common', 'nusach'])
        ...Directory('assets/prayers/home/$dir')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => RegExp(
                    r'(kinah|kinot|eicha|milah|chametz|ilanot|chanukah|hanerot|maoz)_')
                .hasMatch(f.uri.pathSegments.last)),
    ];
    expect(files.length, greaterThan(140));
    for (final file in files) {
      final sections = (jsonDecode(file.readAsStringSync()) as Map)['sections'];
      for (final s in sections as List) {
        final text = switch ((s as Map)['text']) {
          final List<Object?> lines => lines.join(' '),
          final one => one as String,
        };
        final bare =
            text.replaceAll(RegExp('</?(rubric|label)>'), '');
        expect(bare, isNot(matches(RegExp('[\u0591-\u05af<>{}|¦⟨⟩¶\u200b-\u200f]'))),
            reason: file.path);
        expect('<rubric>'.allMatches(text).length,
            '</rubric>'.allMatches(text).length,
            reason: file.path);
        expect(text, isNot(contains('יְיָ')), reason: file.path);
      }
    }
  });
}
