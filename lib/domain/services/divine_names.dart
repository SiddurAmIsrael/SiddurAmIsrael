/// Writes the texts with the holy Names, or with what stands in their place
/// for whoever prefers not to have them on a screen: ה׳ for the Tetragrammaton
/// and for Adnut, and the usual "אלקים" with every form of it.
///
/// Only what is shown changes. The texts, and the search in them, keep the
/// Names.
class DivineNames {
  const DivineNames({required this.areShown});

  final bool areShown;

  static const _marks =
      '[\u0591-\u05BD\u05BF\u05C1\u05C2\u05C4\u05C5\u05C7\u034F\u200D]*';

  static final _names = RegExp(
    // The Tetragrammaton, also with the sign of an abbreviation inside it, and
    // combined with Adnut as in the prayers of intent.
    '(?<name>י$_marksה$_marks(?<vav>ו$_marks)["״]?ה$_marks(?![א-ת])'
    '|יאהדונה["״]?י)'
    // Adnut has a kamatz under the nun; "my master" of a person has not.
    '|(?<adnut>א$_marksד$_marksו?$_marksנ(?=$_marks\u05B8)$_marksי$_marks(?![א-ת]))'
    // "אלהים" and its forms; "אלה" (these) and "אלהם" (to them) are not.
    '|(?<elokim>א$_marksל$_marks)(?:(?<long>ו$_marks)ה(?<end>$_marks)|ה(?=$_marks[יאו]))',
  );

  static final _letter = RegExp('[א-ת]');
  static final _mark = RegExp('[\u0591-\u05C7]');
  static const _hirik = '\u05B4';
  static const _mappik = '\u05BC';

  String write(String text) => areShown
      ? text
      : text.replaceAllMapped(_names, (m) => _instead(text, m as RegExpMatch));

  /// Where [offset] of [text] is in what [write] makes of it. Inside a Name it
  /// is the end of what stands in its place.
  int offsetIn(String text, int offset) {
    if (areShown) return offset;
    var moved = 0;
    for (final m in _names.allMatches(text)) {
      if (m.start >= offset) break;
      final length = _instead(text, m).length;
      if (m.end > offset) return m.start + moved + length;
      moved += length - (m.end - m.start);
    }
    return offset + moved;
  }

  static String _instead(String text, RegExpMatch m) {
    final elokim = m.namedGroup('elokim');
    if (elokim != null) {
      final end = (m.namedGroup('end') ?? '').replaceAll(_mappik, '');
      return '$elokim${m.namedGroup('long') ?? ''}ק$end';
    }
    // With the vowels of "Elohim" it is read so, mostly next to Adnut.
    if (m.namedGroup('vav')?.contains(_hirik) ?? false) {
      return _hasPrefix(text, m.start) ? 'אלֹקִים' : 'אֱלֹקִים';
    }
    return 'ה׳';
  }

  static bool _hasPrefix(String text, int start) {
    var i = start - 1;
    while (i >= 0 && _mark.hasMatch(text[i])) {
      if (text[i] == '\u05BE') return false; // a maqaf joins another word
      i--;
    }
    return i >= 0 && _letter.hasMatch(text[i]);
  }
}
