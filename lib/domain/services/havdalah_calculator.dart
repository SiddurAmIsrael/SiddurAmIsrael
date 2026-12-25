import 'package:kosher_dart/kosher_dart.dart';

import 'package:siddur_am_israel_chai/domain/entities/havdalah_time.dart';

extension HavdalahCalculator on HavdalahTime {
  /// The end of Shabbat or Yom Tov on the day of [sun]. Null where the sun
  /// does not set or does not sink low enough.
  DateTime? on(ComplexZmanimCalendar sun) {
    final minutes = minutesAfterSunset;
    return minutes == null
        ? sun.getTzaisGeonim8Point5Degrees()
        : sun.getSunset()?.add(Duration(minutes: minutes));
  }
}
