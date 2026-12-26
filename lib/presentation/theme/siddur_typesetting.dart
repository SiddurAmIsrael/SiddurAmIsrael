/// Marks in the text of a prayer what a printed siddur sets apart. The tags are
/// those of `parsePrayerText`.
abstract final class SiddurTypesetting {
  /// Read verse by verse, each on its own row.
  static const _inVerses = {'ashrei'};

  static const _wordsOfOneLine = 8;

  /// Whether [text] is a line that stands alone in the middle of the page.
  static bool isShortLine(String text) =>
      !text.trim().contains('\n') &&
      _plain(text).split(' ').length <= _wordsOfOneLine;

  /// [text] with its opening word large when it [opens] a section, and the
  /// first word of each numbered passage or verse in bold.
  static String set(String text, {required String id, required bool opens}) {
    var result = text.trimRight();
    if (_inVerses.contains(id)) {
      result = result
          .replaceAll(': ', ':\n')
          .replaceAllMapped(_rowStart, (m) => '<first>${m[0]}</first>');
    } else {
      result = result.replaceAllMapped(
        _afterLabel,
        (m) => '${m[1]}<first>${m[2]}</first>',
      );
    }
    if (!opens || isShortLine(text)) return result;
    return result.replaceFirstMapped(
      _opening,
      (m) => '${m[1]}<opening>${m[2]}</opening>',
    );
  }

  static String _plain(String text) => text
      .replaceAll(RegExp('<(rubric|label)>.*?</\\1>', dotAll: true), ' ')
      .replaceAll(RegExp('<[^>]+>'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static final _rowStart = RegExp(r'(?<=^|\n)[^\s<]+');
  static final _afterLabel = RegExp(r'(<label>[^<]*</label>\s*)([^\s<]+)');

  /// The first word said, after any instruction or number before it.
  static final _opening = RegExp(
    r'^((?:\s*<(?:rubric|label)>[^<]*</(?:rubric|label)>)*\s*(?:<today>)?\s*)'
    r'(?:<first>)?([^\s<]+)(?:</first>)?',
  );
}
