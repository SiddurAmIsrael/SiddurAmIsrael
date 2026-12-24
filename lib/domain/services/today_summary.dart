import 'package:siddur_am_israel_chai/domain/entities/assembled_segment.dart';
import 'package:siddur_am_israel_chai/domain/entities/day_flags.dart';

/// Something that differs from an ordinary weekday in one prayer.
enum TodayChange {
  noTachanun,
  yaalehVeyavo,
  alHanisim,
  aseretYemeiTeshuva,
  atahChonantanu,
  anenu,
  nachem,
  meeinHameora,
  avinuMalkeinu,
  selichot,
  hallel,
  halfHallel,
  lulav,
  hoshanot,
  torahReading,
  megillah,
  musaf,
  barchiNafshi,
  ladavid,
  shofar,
  vihiNoam,
  sefiratHaomer,
}

/// Names what is different today in an assembled prayer, in the order it is
/// said. Built from the text actually shown, so it can never announce an
/// addition that the prayer does not contain.
class TodaySummary {
  const TodaySummary();

  /// Segment-id prefix, the flag that must also be active (if any), and what
  /// it means. The first match wins.
  static const List<(String, String?, TodayChange)> _rules = [
    ('amidah_musaf', null, TodayChange.musaf),
    ('musaf', null, TodayChange.musaf),
    ('amidah_retzeh', null, TodayChange.yaalehVeyavo),
    ('bhm_yaaleh', null, TodayChange.yaalehVeyavo),
    ('bhm_em_yaaleh', null, TodayChange.yaalehVeyavo),
    ('amidah_modim', DayFlag.alHaNisim, TodayChange.alHanisim),
    ('amidah_modim', null, TodayChange.aseretYemeiTeshuva),
    ('bhm_al_hanisim', null, TodayChange.alHanisim),
    ('bhm_em_al_hanisim', null, TodayChange.alHanisim),
    ('amidah_avot', null, TodayChange.aseretYemeiTeshuva),
    ('amidah_gevurot', null, TodayChange.aseretYemeiTeshuva),
    ('amidah_kedushah_hashem', null, TodayChange.aseretYemeiTeshuva),
    ('amidah_mishpat', null, TodayChange.aseretYemeiTeshuva),
    ('amidah_daat', null, TodayChange.atahChonantanu),
    ('amidah_shema_koleinu', null, TodayChange.anenu),
    ('amidah_yerushalayim', null, TodayChange.nachem),
    ('ms_date', null, TodayChange.meeinHameora),
    ('avinu_malkeinu', null, TodayChange.avinuMalkeinu),
    ('selichot', null, TodayChange.selichot),
    ('hallel_half', null, TodayChange.halfHallel),
    ('hallel_rc', null, TodayChange.halfHallel),
    ('hallel', null, TodayChange.hallel),
    ('lulav', null, TodayChange.lulav),
    ('hoshanot', null, TodayChange.hoshanot),
    ('kriah', null, TodayChange.torahReading),
    ('megillah_esther', null, TodayChange.megillah),
    ('barchi_nafshi', null, TodayChange.barchiNafshi),
    ('ladavid', null, TodayChange.ladavid),
    ('shofar', null, TodayChange.shofar),
    ('vihi_noam', null, TodayChange.vihiNoam),
    ('sefirat_haomer', null, TodayChange.sefiratHaomer),
  ];

  /// Musaf's own Amidah is today's as a whole; only insertions into an
  /// ordinary Amidah are announced by name.
  static bool _isMusafAmidah(AssembledSegment s) =>
      s.isToday &&
      s.id.startsWith('amidah_') &&
      !s.id.startsWith('amidah_musaf');

  List<TodayChange> of(
    List<AssembledSegment> segments, {
    required Iterable<String> activeFlags,
    required bool isTachanunService,
  }) {
    final flags = activeFlags.toSet();
    final changes = <TodayChange>{
      if (isTachanunService && flags.contains(DayFlag.skipTachanun))
        TodayChange.noTachanun,
    };
    for (final s in segments) {
      if (!s.isToday && !s.resolvedText.contains('<today>')) continue;
      if (_isMusafAmidah(s)) continue;
      for (final (prefix, flag, change) in _rules) {
        if (!s.id.startsWith(prefix)) continue;
        if (flag != null && !flags.contains(flag)) continue;
        changes.add(change);
        break;
      }
    }
    return changes.toList();
  }
}
