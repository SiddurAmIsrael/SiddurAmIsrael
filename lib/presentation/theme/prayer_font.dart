/// The fonts the user can choose from for the text of the prayers and Tehillim.
/// All of them are bundled.
enum PrayerFont {
  notoSerif('NotoSerifHebrew', hasTeamim: true),
  frankRuhl('FrankRuhlLibre'),
  david('DavidLibre', hasMeteg: false),
  cardo('Cardo', hasTeamim: true),
  notoSans('NotoSansHebrew', hasTeamim: true),
  alef('Alef', hasMeteg: false),
  rashi('NotoRashiHebrew', hasTeamim: true);

  const PrayerFont(
    this.family, {
    this.hasTeamim = false,
    this.hasMeteg = true,
  });

  final String family;

  /// Whether it can write the cantillation marks.
  final bool hasTeamim;

  /// Whether it can write the meteg, the small line of the stressed syllable.
  final bool hasMeteg;

  /// The font saved as [name], or the default for an unknown one.
  static PrayerFont byName(String name) =>
      values.firstWhere((f) => f.name == name, orElse: () => notoSerif);

  /// The font for [text]: this one, or the default where [text] has
  /// cantillation marks that this one cannot write.
  PrayerFont forText(String text) =>
      hasTeamim || !_teamim.hasMatch(text) ? this : notoSerif;

  /// [text] with only what this font can write. One missing mark would
  /// otherwise put its whole letter in another font.
  String write(String text) {
    final plain = text.replaceAllMapped(
      _joined,
      (m) => '${_letters[m.group(0)]}\u05BC',
    );
    return hasMeteg ? plain : plain.replaceAll('\u05BD', '');
  }

  static final _teamim = RegExp('[\u0591-\u05AE]');

  /// Letters written as one character with their dagesh.
  static const _letters = {
    '\uFB31': '\u05D1',
    '\uFB39': '\u05D9',
    '\uFB3B': '\u05DB',
  };
  static final _joined = RegExp('[\uFB31\uFB39\uFB3B]');
}
