import 'package:siddur_am_israel_chai/domain/entities/havdalah_time.dart';

/// A location used for zmanim calculation.
///
/// Immutable value object. The canonical offline list lives in
/// `lib/core/data/cities.dart` ([kCities]); the user picks one in Settings.
class City {
  const City({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.elevation,
    required this.candleLightingMinutes,
    required this.inIsrael,
    this.timeZone,
    this.havdalah = HavdalahTime.degrees8Point5,
  });

  /// The customs offered besides that of the place, in minutes.
  static const candleLightingChoices = [15, 18, 20, 22, 30, 40];

  /// Stable key persisted in settings, e.g. `'jerusalem'`.
  final String id;

  /// Hebrew display name, e.g. `'ירושלים'`.
  final String name;

  final double latitude;
  final double longitude;

  /// Metres above sea level (affects sunrise/sunset slightly).
  final double elevation;

  /// Minutes before sunset for candle lighting.
  /// By default 40 in Jerusalem and 20 everywhere else.
  final int candleLightingMinutes;

  /// Whether the city is in Eretz Yisrael — drives one-day vs two-day Yom Tov
  /// and Chol HaMoed length in the calendar.
  final bool inIsrael;

  /// Name of the time zone, such as `'Europe/London'`. Null for the place where
  /// the phone is, whose clock is that of the phone.
  final String? timeZone;

  final HavdalahTime havdalah;

  /// The same place with the user's own customs. A null [candleMinutes] keeps
  /// that of the place.
  City withCustoms({int? candleMinutes, required HavdalahTime havdalah}) =>
      City(
        id: id,
        name: name,
        latitude: latitude,
        longitude: longitude,
        elevation: elevation,
        candleLightingMinutes: candleMinutes ?? candleLightingMinutes,
        inIsrael: inIsrael,
        timeZone: timeZone,
        havdalah: havdalah,
      );
}
