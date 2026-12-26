import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:siddur_am_israel_chai/domain/entities/reading_position.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim_dedication.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim_progress.dart';
import 'package:siddur_am_israel_chai/domain/entities/yahrzeit.dart';
import 'package:siddur_am_israel_chai/domain/repositories/i_reading_repository.dart';

/// Stores each item as JSON under a `v1.reading.*` key. An unreadable value is
/// treated as absent, so a damaged entry never blocks a prayer.
class ReadingRepositoryImpl implements IReadingRepository {
  const ReadingRepositoryImpl(this._prefs);

  final SharedPreferences _prefs;

  static const _prayer = 'v1.reading.prayer.';
  static const _bookmark = 'v1.reading.tehillim_bookmark';
  static const _progress = 'v1.reading.tehillim_progress';
  static const _dedications = 'v1.reading.tehillim_names';
  static const _yahrzeits = 'v1.reading.yahrzeits';

  T? _read<T>(String key, T? Function(dynamic json) parse) {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      return parse(jsonDecode(raw));
    } on Object {
      return null;
    }
  }

  Future<void> _write(String key, Object? json) => json == null
      ? _prefs.remove(key)
      : _prefs.setString(key, jsonEncode(json));

  @override
  PrayerPosition? prayerPosition(String prayerId) => _read(
        '$_prayer$prayerId',
        (j) => PrayerPosition(
          section: j['section'] as String,
          fraction: (j['fraction'] as num).toDouble(),
          savedAt: DateTime.parse(j['saved_at'] as String),
        ),
      );

  @override
  Future<void> savePrayerPosition(String prayerId, PrayerPosition? p) =>
      _write(
        '$_prayer$prayerId',
        p == null
            ? null
            : {
                'section': p.section,
                'fraction': p.fraction,
                'saved_at': p.savedAt.toIso8601String(),
              },
      );

  @override
  TehillimBookmark? tehillimBookmark() => _read(_bookmark, (j) {
        final passages = [
          for (final p in j['passages'] as List)
            TehillimPassage(
              p[0] as int,
              fromVerse: p[1] as int,
              toVerse: p[2] as int?,
            ),
        ];
        final index = j['index'] as int;
        if (index < 0 || index >= passages.length) return null;
        return TehillimBookmark(
          title: j['title'] as String,
          portion: TehillimPortion(passages),
          index: index,
          openingId: j['opening'] as String?,
          closingId: j['closing'] as String?,
        );
      });

  @override
  Future<void> saveTehillimBookmark(TehillimBookmark? b) => _write(
        _bookmark,
        b == null
            ? null
            : {
                'title': b.title,
                'index': b.index,
                'opening': b.openingId,
                'closing': b.closingId,
                'passages': [
                  for (final p in b.portion.passages)
                    [p.chapter, p.fromVerse, p.toVerse],
                ],
              },
      );

  @override
  TehillimProgress tehillimProgress() =>
      _read(
        _progress,
        (j) => TehillimProgress(
          read: {...(j['read'] as List).cast<int>()},
          completed: j['completed'] as int,
        ),
      ) ??
      const TehillimProgress();

  @override
  Future<void> saveTehillimProgress(TehillimProgress p) => _write(
        _progress,
        {'read': p.read.toList()..sort(), 'completed': p.completed},
      );

  @override
  List<TehillimDedication> dedications() =>
      _read(
        _dedications,
        (j) => [
          for (final d in j as List)
            TehillimDedication(
              name: d['name'] as String,
              kind: DedicationKind.values.byName(d['kind'] as String),
            ),
        ],
      ) ??
      const [];

  @override
  Future<void> saveDedications(List<TehillimDedication> dedications) => _write(
        _dedications,
        [
          for (final d in dedications) {'name': d.name, 'kind': d.kind.name},
        ],
      );

  @override
  List<Yahrzeit> yahrzeits() =>
      _read(
        _yahrzeits,
        (j) => [
          for (final y in j as List)
            Yahrzeit(
              name: y['name'] as String,
              year: y['year'] as int,
              month: y['month'] as int,
              day: y['day'] as int,
              adar: AdarCustom.values.asNameMap()[y['adar']],
            ),
        ],
      ) ??
      const [];

  @override
  Future<void> saveYahrzeits(List<Yahrzeit> yahrzeits) => _write(
        _yahrzeits,
        [
          for (final y in yahrzeits)
            {
              'name': y.name,
              'year': y.year,
              'month': y.month,
              'day': y.day,
              'adar': y.adar?.name,
            },
        ],
      );
}
