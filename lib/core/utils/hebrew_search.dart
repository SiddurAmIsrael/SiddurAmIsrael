/// Hebrew text reduced to what a search compares: letters only, without
/// vowels, cantillation or punctuation, and with final letters as ordinary
/// ones. Every letter remembers its place in the original.
class HebrewSearchText {
  HebrewSearchText(this.original) {
    final letters = <String>[' '];
    final places = <int>[0];
    var word = 0;

    void add(String letter, int place) {
      letters.add(letter);
      places.add(place);
      word++;
    }

    void endWord(int place) {
      if (word == 0) return;
      letters.add(' ');
      places.add(place);
      word = 0;
    }

    for (var i = 0; i < original.length; i++) {
      final c = original.codeUnitAt(i);
      if (_isMark(c)) continue;
      final char = original[i];
      if (_quotes.contains(char)) {
        // ה׳ stands for the Name, also after a prefix.
        final endsWord =
            i + 1 == original.length || !_isLetter(original.codeUnitAt(i + 1));
        if (endsWord && (word == 1 || word == 2) && letters.last == 'ה') {
          letters.removeLast();
          final place = places.removeLast();
          for (final l in const ['י', 'ה', 'ו', 'ה']) {
            add(l, place);
          }
        }
        continue;
      }
      final letter = _finals[char] ?? char.toLowerCase();
      if (_isLetter(c) || _wordCharacter.hasMatch(letter)) {
        add(letter, i);
      } else {
        endWord(i);
      }
    }
    endWord(original.length);
    _letters = _plainNames(letters.join());
    _places = places;
  }

  final String original;
  late final String _letters;
  late final List<int> _places;

  bool get isEmpty => _letters.trim().isEmpty;

  /// The words, as compared.
  List<String> get words =>
      _letters.trim().split(' ').where((w) => w.isNotEmpty).toList();

  static const _quotes = {'׳', '״', "'", '"', '’', '”', '‘', '“'};
  static const _finals = {'ך': 'כ', 'ם': 'מ', 'ן': 'נ', 'ף': 'פ', 'ץ': 'צ'};
  static final _wordCharacter = RegExp(r'[\p{L}\p{N}]', unicode: true);

  static bool _isLetter(int c) => c >= 0x05D0 && c <= 0x05EA;

  /// Vowels, dots and cantillation, but not the maqaf that joins two words.
  static bool _isMark(int c) =>
      (c >= 0x0591 && c <= 0x05BD) ||
      c == 0x05BF ||
      c == 0x05C1 ||
      c == 0x05C2 ||
      (c >= 0x05C4 && c <= 0x05C7 && c != 0x05C6) ||
      c == 0x034F ||
      (c >= 0x200B && c <= 0x200F);

  /// "אלוקינו" is the everyday spelling of "אלהינו".
  static String _plainNames(String letters) => letters.replaceAllMapped(
        RegExp('(אלו?)ק(?=י|ימ)'),
        (m) => '${m[1]}ה',
      );
}

/// What the reader typed, ready to be looked for in a [HebrewSearchText].
class HebrewSearchQuery {
  HebrewSearchQuery(String typed) : text = HebrewSearchText(typed);

  final HebrewSearchText text;

  /// One letter would match nearly everything.
  bool get isTooShort => text.words.join().length < 2;

  late final RegExp _exact = _pattern(text.words);

  /// While a word is being typed its last ו or י may be one that the text
  /// spells without.
  late final RegExp? _partial = () {
    final words = text.words;
    final last = words.last;
    if (last.length < 3 || !_silent.contains(last[last.length - 1])) {
      return null;
    }
    return _pattern([
      ...words.take(words.length - 1),
      last.substring(0, last.length - 1),
    ]);
  }();

  bool get hasPartial => _partial != null;

  static const _silent = {'ו', 'י'};
  static const _prefixes = 'ו?(?:לכש|כש|מש|ש)?[הבכלמ]{0,2}';

  /// Full and defective spelling are the same: inside a word a ו or י may be
  /// left out or added, but not exchanged, so that קידוש finds קדש and not
  /// קדיש. The last word may go on.
  static RegExp _pattern(List<String> words) {
    String spelled(String word) {
      final out = StringBuffer();
      var silent = '';
      for (var i = 0; i < word.length; i++) {
        final isInside = i > 0 && i < word.length - 1;
        if (isInside && _silent.contains(word[i])) {
          silent += word[i];
          continue;
        }
        if (i > 0) out.write('[${silent.isEmpty ? 'וי' : silent}]{0,2}');
        out.write(RegExp.escape(word[i]));
        silent = '';
      }
      return out.toString();
    }

    return RegExp('(?<= )$_prefixes${words.map(spelled).join(' ')}');
  }

  /// Where the words stand in the original of [other], or null.
  ({int start, int end})? findIn(HebrewSearchText other, {bool partial = false}) {
    final pattern = partial ? _partial : _exact;
    final m = pattern?.firstMatch(other._letters);
    if (m == null) return null;
    // The mark covers whole words.
    var end = other._letters.indexOf(' ', m.end);
    if (end < 0) end = other._letters.length - 1;
    return (start: other._places[m.start], end: other._places[end]);
  }
}
