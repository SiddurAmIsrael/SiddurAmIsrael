import 'package:siddur_am_israel_chai/domain/entities/tehillim.dart';

/// Which chapters were read on the way to finishing the book, and how many
/// times it was finished.
class TehillimProgress {
  const TehillimProgress({this.read = const {}, this.completed = 0});

  final Set<int> read;
  final int completed;

  double get fraction => read.length / TehillimBook.chapterCount;

  /// The chapters that [portion] finishes. Psalm 119 is split over two days
  /// and counts with its second half.
  static Set<int> chaptersOf(TehillimPortion portion) => {
        for (final p in portion.passages)
          if (p.toVerse == null) p.chapter,
      };

  bool hasRead(Set<int> chapters) =>
      chapters.isNotEmpty && read.containsAll(chapters);

  /// Marks [chapters]; reading the last missing one finishes the book and
  /// starts a new round.
  TehillimProgress mark(Set<int> chapters) {
    final next = {...read, ...chapters};
    return next.length >= TehillimBook.chapterCount
        ? TehillimProgress(completed: completed + 1)
        : TehillimProgress(read: next, completed: completed);
  }

  TehillimProgress unmark(Set<int> chapters) => TehillimProgress(
      read: read.difference(chapters), completed: completed);

  TehillimProgress restart() => TehillimProgress(completed: completed);
}
