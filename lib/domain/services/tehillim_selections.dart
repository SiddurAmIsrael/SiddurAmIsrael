import 'package:siddur_am_israel_chai/domain/entities/tehillim.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim_dedication.dart';

/// Customary selections of Tehillim that are not a run of chapters.
class TehillimSelections {
  const TehillimSelections();

  /// The ten psalms of תיקון הכללי (Likutei Moharan I 205, II 92).
  static const _tikkunHaklali = [
    16, 32, 41, 42, 59, 77, 90, 105, 137, 150, //
  ];

  /// The 36 psalms printed in Tehillim for the sick.
  static const _refua = [
    20, 6, 9, 13, 16, 17, 18, 22, 23, 28, 30, 31, 32, 33, 37, 38, 39, 41, //
    49, 55, 56, 69, 86, 88, 89, 90, 91, 102, 103, 104, 107, 116, 118, 142, //
    143, 148,
  ];

  /// The psalms said at a memorial.
  static const _iluiNeshama = [33, 16, 17, 72, 91, 104, 130];

  /// Said from Psalm 119 after the letters of the name.
  static const _closingLetters = {
    DedicationKind.refua: 'קרעשטן',
    DedicationKind.iluiNeshama: 'נשמה',
  };

  static const _alphabet = 'אבגדהוזחטיכלמנסעפצקרשת';
  static const _finals = {'ך': 'כ', 'ם': 'מ', 'ן': 'נ', 'ף': 'פ', 'ץ': 'צ'};
  static const _versesPerLetter = 8;

  TehillimPortion get tikkunHaklali =>
      TehillimPortion([for (final c in _tikkunHaklali) TehillimPassage(c)]);

  /// The psalms for the person, then the eight verses of Psalm 119 for each
  /// letter of the name and of the customary closing word.
  TehillimPortion forPerson(TehillimDedication dedication) {
    final chapters = switch (dedication.kind) {
      DedicationKind.refua => _refua,
      DedicationKind.iluiNeshama => _iluiNeshama,
    };
    return TehillimPortion([
      for (final c in chapters) TehillimPassage(c),
      ...lettersOf(dedication.name + _closingLetters[dedication.kind]!),
    ]);
  }

  /// The stanzas of Psalm 119 that spell [text]; anything but a Hebrew letter
  /// is ignored.
  List<TehillimPassage> lettersOf(String text) => [
        for (final char in text.split(''))
          if (_alphabet.indexOf(_finals[char] ?? char) case final i
              when i >= 0)
            TehillimPassage(
              119,
              fromVerse: i * _versesPerLetter + 1,
              toVerse: (i + 1) * _versesPerLetter,
            ),
      ];

  static bool hasHebrewLetter(String text) => RegExp('[א-ת]').hasMatch(text);
}
