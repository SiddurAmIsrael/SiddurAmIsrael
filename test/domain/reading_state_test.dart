import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/domain/entities/reading_position.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim_progress.dart';

void main() {
  group('PrayerPosition', () {
    final saved = DateTime(2026, 12, 24, 8);
    PrayerPosition at(double f) =>
        PrayerPosition(section: 'עמידה', fraction: f, savedAt: saved);

    test('is offered a while after stopping in the middle', () {
      final later = saved.add(const Duration(minutes: 40));
      expect(at(0.4).isWorthResuming(later), isTrue);
      expect(at(0.01).isWorthResuming(later), isFalse);
      expect(at(0.98).isWorthResuming(later), isFalse);
    });

    test("does not leak into another day's prayer", () {
      expect(at(0.4).isWorthResuming(saved.add(const Duration(days: 1))),
          isFalse);
      expect(at(0.4).isWorthResuming(saved.subtract(const Duration(hours: 1))),
          isFalse);
    });
  });

  group('TehillimProgress', () {
    test('Psalm 119 counts with its second half only', () {
      expect(
        TehillimProgress.chaptersOf(const TehillimPortion(
            [TehillimPassage(119, fromVerse: 1, toVerse: 96)])),
        isEmpty,
      );
      expect(
        TehillimProgress.chaptersOf(
            const TehillimPortion([TehillimPassage(119, fromVerse: 97)])),
        {119},
      );
    });

    test('marks, unmarks and restarts', () {
      final p = const TehillimProgress(completed: 2).mark({1, 2, 3});
      expect(p.hasRead({1, 2}), isTrue);
      expect(p.unmark({2}).read, {1, 3});
      expect(p.restart().read, isEmpty);
      expect(p.restart().completed, 2);
    });

    test('the last chapter finishes the book and starts a new round', () {
      final almost =
          TehillimProgress(read: {for (var c = 1; c < 150; c++) c});
      final done = almost.mark({150});
      expect(done.completed, 1);
      expect(done.read, isEmpty);
    });

    test('nothing to read is never read', () {
      expect(const TehillimProgress().hasRead({}), isFalse);
    });
  });
}
