import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim_dedication.dart';
import 'package:siddur_am_israel_chai/domain/services/tehillim_selections.dart';

void main() {
  const selections = TehillimSelections();

  test('Tikkun HaKlali is its ten psalms in order', () {
    expect(selections.tikkunHaklali.passages.map((p) => p.chapter),
        [16, 32, 41, 42, 59, 77, 90, 105, 137, 150]);
  });

  test('a name maps to stanzas of Psalm 119, final letters included', () {
    expect(selections.lettersOf('אם ת'), const [
      TehillimPassage(119, fromVerse: 1, toVerse: 8),
      TehillimPassage(119, fromVerse: 97, toVerse: 104),
      TehillimPassage(119, fromVerse: 169, toVerse: 176),
    ]);
  });

  test('vowels, punctuation and Latin letters are ignored', () {
    expect(selections.lettersOf('דָּ-d'), hasLength(1));
    expect(TehillimSelections.hasHebrewLetter('David'), isFalse);
  });

  test('healing: 36 psalms, the name, then קרע שטן', () {
    final p = selections.forPerson(const TehillimDedication(
        name: 'משה בן שרה', kind: DedicationKind.refua));
    expect(p.passages.takeWhile((x) => x.chapter != 119), hasLength(36));
    expect(p.passages.where((x) => x.chapter == 119), hasLength(8 + 6));
    expect(p.first.chapter, 20);
  });

  test('memorial: seven psalms, the name, then נשמה', () {
    final p = selections.forPerson(const TehillimDedication(
        name: 'שרה', kind: DedicationKind.iluiNeshama));
    expect(p.passages.map((x) => x.chapter).take(7),
        [33, 16, 17, 72, 91, 104, 130]);
    expect(p.passages.skip(7), hasLength(3 + 4));
    expect(p.last, const TehillimPassage(119, fromVerse: 33, toVerse: 40));
  });
}
