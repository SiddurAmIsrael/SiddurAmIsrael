import 'package:kosher_dart/kosher_dart.dart';

import 'package:siddur_am_israel_chai/domain/entities/havdalah_time.dart';

extension HavdalahCalculator on HavdalahTime {
  /// The end of Shabbat or Yom Tov on the day of [sun]. Null where the sun
  /// does not set or does not sink low enough.
  ///
  /// Outside Eretz Yisrael a number of minutes never comes before the stricter
  /// nightfall: the further from the equator, the longer it takes to get dark.
  /// In a London summer that is 75 minutes, more than even Rabbeinu Tam's 72.
  DateTime? on(ComplexZmanimCalendar sun, {required bool inIsrael}) {
    final minutes = minutesAfterSunset;
    final stars = sun.getTzaisGeonim8Point5Degrees();
    if (minutes == null) return stars;
    final fixed = sun.getSunset()?.add(Duration(minutes: minutes));
    if (inIsrael || fixed == null) return fixed;
    return stars == null || stars.isAfter(fixed) ? stars : fixed;
  }
}
