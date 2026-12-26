import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/core/data/cities.dart';
import 'package:siddur_am_israel_chai/domain/entities/calendar_day.dart';
import 'package:siddur_am_israel_chai/domain/entities/city.dart';
import 'package:siddur_am_israel_chai/data/datasources/device/location_datasource.dart';
import 'package:siddur_am_israel_chai/domain/services/calendar_service.dart';
import 'package:siddur_am_israel_chai/domain/services/city_clock.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';

/// Today in [city], at noon (stable for date arithmetic).
DateTime calendarToday(City city) {
  final n = city.local(DateTime.now());
  return DateTime(n.year, n.month, n.day, 12);
}

final calendarDayServiceProvider =
    Provider<CalendarService>((ref) => const CalendarService());

/// The fixed city chosen in settings (default Jerusalem).
final selectedCityProvider = Provider<City>((ref) {
  final id = ref.watch(selectedCityIdProvider);
  return cityById(id);
});

final locationDatasourceProvider =
    Provider<LocationDatasource>((ref) => const LocationDatasource());

/// Resolves the device's GPS location to a [City] when mode is 'gps'.
/// Null when mode is 'city' or location is unavailable/denied.
final currentLocationProvider = FutureProvider<City?>((ref) async {
  if (ref.watch(locationModeProvider) != 'gps') return null;
  return ref.watch(locationDatasourceProvider).currentCity();
});

/// The city actually used for zmanim: GPS location when mode is 'gps' and it
/// resolved, otherwise the fixed selected city.
/// It carries the user's customs for candle lighting and havdalah, so all that
/// shows these times agrees.
final effectiveCityProvider = Provider<City>((ref) {
  return ref.watch(_placeProvider).withCustoms(
        candleMinutes: ref.watch(candleLightingMinutesProvider),
        havdalah: ref.watch(havdalahTimeProvider),
      );
});

final _placeProvider = Provider<City>((ref) {
  if (ref.watch(locationModeProvider) == 'gps') {
    final gps = ref.watch(currentLocationProvider).valueOrNull;
    if (gps != null) return gps;
  }
  return ref.watch(selectedCityProvider);
});

/// Gregorian date whose Hebrew month is displayed in the grid (default today).
final calendarAnchorProvider = StateProvider<DateTime>(
    (ref) => calendarToday(ref.read(effectiveCityProvider)));

/// The day whose full info is shown below the grid (default today).
final calendarSelectedDayProvider =
    StateProvider<DateTime>(
        (ref) => calendarToday(ref.read(effectiveCityProvider)));

/// Full info (Hebrew date, holidays, Daf, all zmanim) for a day at the
/// selected city. The upcoming-events list is always measured from today,
/// not from the browsed date.
final calendarDayProvider = Provider.family<CalendarDay, DateTime>((ref, date) {
  final city = ref.watch(effectiveCityProvider);
  return ref
      .watch(calendarDayServiceProvider)
      .dayFor(date, city, upcomingBase: calendarToday(city));
});
