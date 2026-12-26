import 'package:kosher_dart/kosher_dart.dart';

import 'package:siddur_am_israel_chai/domain/entities/day_flags.dart';
import 'package:siddur_am_israel_chai/domain/entities/user_context.dart';

/// Which parts of Tikkun Chatzot are said on a night (שו״ע או״ח א׳ ג׳, and
/// פרי עץ חיים, שער תיקון חצות).
///
/// * Neither on Shabbat, Yom Tov and Chol HaMoed Pesach.
/// * Tikkun Rachel alone on Tisha B'Av.
/// * Tikkun Leah alone when Tachanun is not said, during the Omer, the Ten Days
///   of Repentance and Chol HaMoed Sukkot, and in Eretz Yisrael in a shemitah
///   year.
///
/// In Chabad, Tikkun Leah is said on every night on which there is no
/// Tachanun, Shabbat and Yom Tov included (Siddur Torah Or).
class TikkunChatzot {
  const TikkunChatzot();

  /// The flags of the night that opens [hebrewDay], whose context is [day].
  Set<String> flagsFor(DateTime hebrewDay, UserContext day) {
    final calendar = JewishCalendar.fromDateTime(hebrewDay)
      ..inIsrael = day.isInIsrael;
    final flags = day.activeFlags.toSet();

    if (calendar.isAssurBemelacha() ||
        flags.contains(DayFlag.cholHamoedPesach)) {
      return day.nusach == 'chabad'
          ? const {DayFlag.tikkunLeah}
          : const {DayFlag.tikkunNone};
    }
    if (flags.contains(DayFlag.tishaBaav)) return const {DayFlag.tikkunRachel};

    final hasTachanun = !flags.contains(DayFlag.skipTachanun);
    final isShemitah =
        day.isInIsrael && calendar.getJewishYear() % _shemitahCycle == 0;
    final isLeahOnly =
        !hasTachanun ||
        isShemitah ||
        flags.contains(DayFlag.omerPeriod) ||
        flags.contains(DayFlag.asaretYemeiTeshuva) ||
        flags.contains(DayFlag.cholHamoedSukkot);
    return {
      DayFlag.tikkunLeah,
      if (!isLeahOnly) DayFlag.tikkunRachel,
      if (hasTachanun) DayFlag.tikkunVidui,
    };
  }

  static const _shemitahCycle = 7;
}
