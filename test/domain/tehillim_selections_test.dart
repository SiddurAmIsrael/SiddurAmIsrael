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

  test('healing: only the letters of the name', () {
    final p = selections.forPerson(const TehillimDedication(
        name: 'משה בן שרה', kind: DedicationKind.refua));
    expect(p.passages, selections.lettersOf('משהבנשרה'));
    expect(p.passages, hasLength(8));
  });

  test('memorial: the letters of the name, then נשמה', () {
    final p = selections.forPerson(const TehillimDedication(
        name: 'שרה', kind: DedicationKind.iluiNeshama));
    expect(p.passages, selections.lettersOf('שרהנשמה'));
    expect(p.last, const TehillimPassage(119, fromVerse: 33, toVerse: 40));
  });

  test('the psalms some say before the letters', () {
    List<int> of(DedicationKind kind) =>
        [for (final p in selections.customaryFor(kind)) p.chapter];
    expect(of(DedicationKind.refua), hasLength(36));
    expect(of(DedicationKind.refua).first, 20);
    expect(of(DedicationKind.iluiNeshama), [33, 16, 17, 72, 91, 104, 130]);
  });
}
