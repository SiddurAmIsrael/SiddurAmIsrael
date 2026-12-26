import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/data/repositories/reading_repository_impl.dart';
import 'package:siddur_am_israel_chai/domain/entities/reading_position.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim_dedication.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim_progress.dart';
import 'package:siddur_am_israel_chai/domain/entities/yahrzeit.dart';
import 'package:siddur_am_israel_chai/domain/repositories/i_reading_repository.dart';
import 'package:siddur_am_israel_chai/domain/services/tehillim_selections.dart';
import 'package:siddur_am_israel_chai/domain/services/yahrzeit_calendar.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';

final readingRepositoryProvider = Provider<IReadingRepository>(
  (ref) => ReadingRepositoryImpl(ref.watch(sharedPreferencesProvider)),
);

final tehillimSelectionsProvider =
    Provider<TehillimSelections>((ref) => const TehillimSelections());

/// Where the reader stopped in Tehillim, if anywhere.
class TehillimBookmarkNotifier extends Notifier<TehillimBookmark?> {
  @override
  TehillimBookmark? build() =>
      ref.read(readingRepositoryProvider).tehillimBookmark();

  void set(TehillimBookmark? bookmark) {
    state = bookmark;
    ref.read(readingRepositoryProvider).saveTehillimBookmark(bookmark);
  }
}

final tehillimBookmarkProvider =
    NotifierProvider<TehillimBookmarkNotifier, TehillimBookmark?>(
        TehillimBookmarkNotifier.new);

/// The round of the whole book in progress.
class TehillimProgressNotifier extends Notifier<TehillimProgress> {
  @override
  TehillimProgress build() =>
      ref.read(readingRepositoryProvider).tehillimProgress();

  void _set(TehillimProgress progress) {
    state = progress;
    ref.read(readingRepositoryProvider).saveTehillimProgress(progress);
  }

  /// Returns true when this finished the book.
  bool mark(Set<int> chapters) {
    final before = state.completed;
    _set(state.mark(chapters));
    return state.completed > before;
  }

  void unmark(Set<int> chapters) => _set(state.unmark(chapters));
  void restart() => _set(state.restart());
}

final tehillimProgressProvider =
    NotifierProvider<TehillimProgressNotifier, TehillimProgress>(
        TehillimProgressNotifier.new);

/// The people Tehillim is said for, newest first.
class DedicationsNotifier extends Notifier<List<TehillimDedication>> {
  @override
  List<TehillimDedication> build() =>
      ref.read(readingRepositoryProvider).dedications();

  void _set(List<TehillimDedication> list) {
    state = list;
    ref.read(readingRepositoryProvider).saveDedications(list);
  }

  void add(TehillimDedication d) =>
      _set([d, ...state.where((other) => other != d)]);

  void remove(TehillimDedication d) =>
      _set([...state.where((other) => other != d)]);
}

final dedicationsProvider =
    NotifierProvider<DedicationsNotifier, List<TehillimDedication>>(
        DedicationsNotifier.new);

// ── Yahrzeits ────────────────────────────────────────────────────────────────

/// The yahrzeits the user keeps, newest first.
class YahrzeitsNotifier extends Notifier<List<Yahrzeit>> {
  @override
  List<Yahrzeit> build() => ref.read(readingRepositoryProvider).yahrzeits();

  void _set(List<Yahrzeit> list) {
    state = list;
    ref.read(readingRepositoryProvider).saveYahrzeits(list);
  }

  void add(Yahrzeit y) => _set([y, ...state.where((other) => other != y)]);

  void remove(Yahrzeit y) => _set([...state.where((other) => other != y)]);
}

final yahrzeitsProvider =
    NotifierProvider<YahrzeitsNotifier, List<Yahrzeit>>(YahrzeitsNotifier.new);

final yahrzeitCalendarProvider =
    Provider<YahrzeitCalendar>((ref) => const YahrzeitCalendar());

/// The yahrzeits on the civil day of a date.
final yahrzeitsOnProvider = Provider.family<List<Yahrzeit>, DateTime>(
  (ref, date) => ref.watch(yahrzeitCalendarProvider).on(
        date,
        ref.watch(yahrzeitsProvider),
        nusach: ref.watch(nusachProvider),
      ),
);

/// The yahrzeits of the present Hebrew day, which begins at nightfall.
final yahrzeitsTodayProvider = Provider<List<Yahrzeit>>(
  (ref) => ref.watch(yahrzeitsOnProvider(ref.watch(halachicDayProvider))),
);
