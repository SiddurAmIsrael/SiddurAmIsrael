import 'package:kosher_dart/kosher_dart.dart';

/// When ברכת הלבנה may be said in one Hebrew month.
class KiddushLevanaWindow {
  const KiddushLevanaWindow(this.start, this.end);

  /// The window of [year]/[month]. It opens three days after the molad, or
  /// seven where that is the custom (שו״ע או״ח תכ״ו ד׳), and closes halfway
  /// between one molad and the next (Rema 426:3).
  factory KiddushLevanaWindow.of(
    int year,
    int month, {
    required bool waitsSevenDays,
  }) {
    final molad = moladOf(year, month);
    return KiddushLevanaWindow(
      molad.add(Duration(days: waitsSevenDays ? 7 : 3)),
      molad.add(_halfMonth),
    );
  }

  final DateTime start;
  final DateTime end;

  /// Half of 29 days, 12 hours and 793 parts.
  static const _halfMonth =
      Duration(days: 14, hours: 18, minutes: 22, seconds: 1);

  /// The molad is announced in Jerusalem's mean solar time.
  static const _jerusalemMeanTime =
      Duration(hours: 2, minutes: 20, seconds: 56);

  /// The instant of the molad (UTC).
  static DateTime moladOf(int year, int month) {
    final molad = JewishDate.initDate(
      jewishYear: year,
      jewishMonth: month,
      jewishDayOfMonth: 1,
    ).getMolad();
    return DateTime.utc(
      molad.getGregorianYear(),
      molad.getGregorianMonth(),
      molad.getGregorianDayOfMonth(),
      molad.getMoladHours(),
      molad.getMoladMinutes(),
      // A part (חלק) is 10/3 seconds.
      (molad.getMoladChalakim() * 10 / 3).floor(),
    ).subtract(_jerusalemMeanTime);
  }

  bool contains(DateTime time) => !time.isBefore(start) && time.isBefore(end);
}
