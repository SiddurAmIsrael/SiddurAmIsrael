import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siddur_am_israel_chai/data/repositories/reading_repository_impl.dart';
import 'package:siddur_am_israel_chai/domain/entities/reading_position.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim_dedication.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim_progress.dart';

void main() {
  Future<ReadingRepositoryImpl> repo([Map<String, Object> v = const {}]) async {
    SharedPreferences.setMockInitialValues(v);
    return ReadingRepositoryImpl(await SharedPreferences.getInstance());
  }

  test('empty on first launch', () async {
    final r = await repo();
    expect(r.prayerPosition('shacharit'), isNull);
    expect(r.tehillimBookmark(), isNull);
    expect(r.tehillimProgress().read, isEmpty);
    expect(r.dedications(), isEmpty);
  });

  test('prayer positions are kept per prayer and can be forgotten', () async {
    final r = await repo();
    final at = DateTime(2026, 12, 24, 8, 30);
    await r.savePrayerPosition('shacharit',
        PrayerPosition(section: 'עמידה', fraction: 0.5, savedAt: at));
    expect(r.prayerPosition('mincha'), isNull);
    final p = r.prayerPosition('shacharit')!;
    expect((p.section, p.fraction, p.savedAt), ('עמידה', 0.5, at));
    await r.savePrayerPosition('shacharit', null);
    expect(r.prayerPosition('shacharit'), isNull);
  });

  test('bookmark round-trips with its passages and prayers', () async {
    final r = await repo();
    const portion = TehillimPortion([
      TehillimPassage(16),
      TehillimPassage(119, fromVerse: 9, toVerse: 16),
    ]);
    await r.saveTehillimBookmark(const TehillimBookmark(
        title: 'א', portion: portion, index: 1, openingId: 'o'));
    final b = r.tehillimBookmark()!;
    expect(b.portion, portion);
    expect(b.passage, portion.last);
    expect((b.title, b.openingId, b.closingId), ('א', 'o', null));
  });

  test('progress and names round-trip', () async {
    final r = await repo();
    await r.saveTehillimProgress(
        const TehillimProgress(read: {3, 1}, completed: 4));
    expect(r.tehillimProgress().read, {1, 3});
    expect(r.tehillimProgress().completed, 4);
    const d = TehillimDedication(name: 'שרה', kind: DedicationKind.iluiNeshama);
    await r.saveDedications([d]);
    expect(r.dedications(), [d]);
  });

  test('a damaged entry is treated as absent', () async {
    final r = await repo({
      'v1.reading.tehillim_bookmark':
          '{"title":"x","index":5,"passages":[[1,1,null]]}',
      'v1.reading.tehillim_progress': 'not json',
      'v1.reading.tehillim_names': '[{"name":"x","kind":"other"}]',
    });
    expect(r.tehillimBookmark(), isNull);
    expect(r.tehillimProgress().read, isEmpty);
    expect(r.dedications(), isEmpty);
  });
}
