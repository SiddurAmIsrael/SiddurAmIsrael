/// A chapter, or a run of verses within one, as read in a [TehillimPortion].
/// Chapter and verse numbers are 1-based.
class TehillimPassage {
  const TehillimPassage(this.chapter, {this.fromVerse = 1, this.toVerse});

  final int chapter;
  final int fromVerse;

  /// Inclusive; null means to the end of the chapter.
  final int? toVerse;

  @override
  bool operator ==(Object other) =>
      other is TehillimPassage &&
      other.chapter == chapter &&
      other.fromVerse == fromVerse &&
      other.toVerse == toVerse;

  @override
  int get hashCode => Object.hash(chapter, fromVerse, toVerse);
}

/// Consecutive passages read together, such as one day of the month.
class TehillimPortion {
  const TehillimPortion(this.passages);

  TehillimPortion.chapters(int first, int last)
      : passages = [for (var c = first; c <= last; c++) TehillimPassage(c)];

  final List<TehillimPassage> passages;

  TehillimPassage get first => passages.first;
  TehillimPassage get last => passages.last;

  @override
  bool operator ==(Object other) =>
      other is TehillimPortion &&
      other.passages.length == passages.length &&
      Iterable<int>.generate(passages.length)
          .every((i) => other.passages[i] == passages[i]);

  @override
  int get hashCode => Object.hashAll(passages);
}

/// The full text of ספר תהילים and its attribution.
class TehillimBook {
  const TehillimBook({
    required this.chapters,
    required this.source,
    required this.license,
    required this.changes,
  });

  static const chapterCount = 150;

  /// Verses by chapter, 0-based.
  final List<List<String>> chapters;
  final String source;
  final String license;

  /// What was changed from [source]; the licence requires saying so.
  final String changes;

  /// The verses of [passage] with their 1-based numbers.
  List<(int, String)> versesOf(TehillimPassage passage) {
    final verses = chapters[passage.chapter - 1];
    final last = passage.toVerse ?? verses.length;
    return [
      for (var v = passage.fromVerse; v <= last; v++) (v, verses[v - 1]),
    ];
  }
}
