import 'package:siddur_am_israel_chai/domain/entities/reading_position.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim_dedication.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim_progress.dart';
import 'package:siddur_am_israel_chai/domain/entities/yahrzeit.dart';

/// What the reader has read so far. Everything stays on the device.
abstract class IReadingRepository {
  PrayerPosition? prayerPosition(String prayerId);

  /// Null forgets the position.
  Future<void> savePrayerPosition(String prayerId, PrayerPosition? position);

  TehillimBookmark? tehillimBookmark();
  Future<void> saveTehillimBookmark(TehillimBookmark? bookmark);

  TehillimProgress tehillimProgress();
  Future<void> saveTehillimProgress(TehillimProgress progress);

  List<TehillimDedication> dedications();
  Future<void> saveDedications(List<TehillimDedication> dedications);

  List<Yahrzeit> yahrzeits();
  Future<void> saveYahrzeits(List<Yahrzeit> yahrzeits);
}
