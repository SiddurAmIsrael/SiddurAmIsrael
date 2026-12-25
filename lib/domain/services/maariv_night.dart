import 'package:kosher_dart/kosher_dart.dart';

/// The halachic night a Maariv belongs to.
///
/// Maariv always belongs to the night it opens, never to the day that is
/// ending, even when it is said before nightfall. Its Hebrew date is therefore
/// that of the following civil day, whatever the zman used to end the day.
class MaarivNight {
  const MaarivNight._(this.evening);

  /// The night of the Maariv being said at [now]. In the small hours that is
  /// still the night that began the evening before.
  factory MaarivNight.at(DateTime now) => MaarivNight._(
        DateTime(
            now.year, now.month, now.day - (now.hour < _nightEnds ? 1 : 0), 12),
      );

  static const _nightEnds = 6;

  /// The civil day on whose evening the night began, stamped at noon.
  final DateTime evening;

  /// The civil day whose Hebrew date the night opens, stamped at noon.
  DateTime get hebrewDay =>
      DateTime(evening.year, evening.month, evening.day + 1, 12);

  /// Lasts all night, so ויהי נועם does not vanish at nightfall.
  bool get isMotzaeiShabbat => evening.weekday == DateTime.saturday;

  /// Whether אתה חוננתנו is said: a night leaving Shabbat or Yom Tov for a
  /// weekday or Chol HaMoed (שו״ע או״ח רצ״ד א׳, תצ״א א׳). Not when one holy day
  /// leads into another.
  bool saysAtahChonantanu({required bool inIsrael}) =>
      _isHolyDay(evening, inIsrael) && !_isHolyDay(hebrewDay, inIsrael);

  static bool _isHolyDay(DateTime day, bool inIsrael) =>
      day.weekday == DateTime.saturday ||
      (JewishCalendar.fromDateTime(day)..inIsrael = inIsrael)
          .isYomTovAssurBemelacha();
}
