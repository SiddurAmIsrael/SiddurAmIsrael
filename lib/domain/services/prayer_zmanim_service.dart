import 'package:kosher_dart/kosher_dart.dart';

import 'package:siddur_am_israel_chai/domain/entities/city.dart';
import 'package:siddur_am_israel_chai/domain/entities/prayer_zmanim.dart';
import 'package:siddur_am_israel_chai/domain/services/city_clock.dart';

/// Computes the prayer-time zmanim shown inside the siddur for a given location
/// and civil [date]. Sof zman Shema/Tefila use the GRA (Vilna Gaon) opinion,
/// which kosher_dart provides directly.
class PrayerZmanimService {
  const PrayerZmanimService();

  static const _tzeitAfterSunset = Duration(minutes: 18);

  /// צאת הכוכבים as shown across the app. Not for havdalah, which is later.
  ///
  /// In Eretz Yisrael 18 minutes after sunset; elsewhere, where it takes longer
  /// to get dark, when three medium stars are seen (7.083°). Null where the sun
  /// does not sink that low.
  static DateTime? tzeit(ComplexZmanimCalendar sun, {required bool inIsrael}) =>
      inIsrael
          ? sun.getSunset()?.add(_tzeitAfterSunset)
          : sun.getTzaisGeonim7Point083Degrees();

  PrayerZmanim compute({required City city, required DateTime date}) {
    final geo = GeoLocation.setLocation(
      city.name,
      city.latitude,
      city.longitude,
      date,
    );
    final zc = ComplexZmanimCalendar.intGeoLocation(geo);

    final chatzos = zc.getChatzos();
    DateTime? here(DateTime? t) => t == null ? null : city.local(t);

    return PrayerZmanim(
      sofZmanShmaGra: here(zc.getSofZmanShmaGRA()),
      sofZmanTfilaGra: here(zc.getSofZmanTfilaGRA()),
      sunset: here(zc.getSunset()),
      tzeit: here(tzeit(zc, inIsrael: city.inIsrael)),
      chatzotNight: here(chatzos?.add(const Duration(hours: 12))),
    );
  }
}
