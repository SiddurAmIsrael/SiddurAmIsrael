import 'package:siddur_am_israel_chai/domain/entities/day_flags.dart';

/// Decides which conditional parts of a prayer are there only because of
/// today's date, so the reader can mark them. Seasonal wordings that last
/// half the year (משיב הרוח, טל ומטר) are part of the ordinary prayer.
class TodayMarks {
  const TodayMarks();

  static const _flags = {
    DayFlag.roshChodesh,
    DayFlag.cholHamoedPesach,
    DayFlag.cholHamoedSukkot,
    DayFlag.chanukah,
    DayFlag.purim,
    DayFlag.alHaNisim,
    DayFlag.zochrenu,
    DayFlag.miChamochaAyt,
    DayFlag.hamelech_hakadosh,
    DayFlag.hamelech_hamishpat,
    DayFlag.uchtov,
    DayFlag.bseferChaim,
    DayFlag.asaretYemeiTeshuva,
    DayFlag.avinoMalkeinu,
    DayFlag.fastDay,
    'taanit',
    DayFlag.fast10Tevet,
    DayFlag.fastEsther,
    DayFlag.fast17Tammuz,
    DayFlag.fastGedalia,
    DayFlag.tishaBavMincha,
    DayFlag.bahabSheniKama,
    DayFlag.bahabChamishi,
    DayFlag.bahabSheniBatra,
    DayFlag.atahChonantanu,
    DayFlag.motzaeiShabbat,
    DayFlag.elul,
    DayFlag.ladavid_season,
    DayFlag.omerPeriod,
    DayFlag.fullHallel,
    DayFlag.halfHallel,
    DayFlag.musafContent,
    DayFlag.hoshanotDay,
    DayFlag.lulavDay,
    DayFlag.graSsyDay,
    DayFlag.dayAfterYomKippur,
    DayFlag.kriatHatorahRc,
    DayFlag.kriatHatorahChanukah,
    DayFlag.kriatHatorahPurim,
    DayFlag.rcTevet,
  };

  /// Ordinary parts that only change place on special days.
  static const _ordinary = {
    'chatzi_kaddish',
    'kaddish_titkabal',
    'kaddish_yatom',
    'shir_shel_yom',
    'beit_yaakov',
    'psalm_030',
    'kriat_hatorah_hachnasah',
    'nesiat_kapayim',
  };

  bool matches({required String id, required List<String> conditionFlags}) =>
      !_ordinary.contains(id) && conditionFlags.any(_flags.contains);
}
