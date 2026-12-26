import 'package:timezone/data/latest_10y.dart' as data;
import 'package:timezone/timezone.dart' as tz;

import 'package:siddur_am_israel_chai/domain/entities/city.dart';

/// The clock on the wall in a city, which may not be that of the phone.
extension CityClock on City {
  static final Map<String, tz.Location> _locations = () {
    data.initializeTimeZones();
    return tz.timeZoneDatabase.locations;
  }();

  tz.Location? get _location => timeZone == null ? null : _locations[timeZone];

  /// The same moment, read on the clock of this city. Its hour, day and month
  /// are those of the city; where the zone is not known, those of the phone.
  DateTime local(DateTime moment) {
    final location = _location;
    return location == null
        ? moment.toLocal()
        : tz.TZDateTime.from(moment, location);
  }

  /// The moment when the clock of this city shows what [reading] shows.
  DateTime when(DateTime reading) {
    final location = _location;
    return location == null
        ? reading
        : tz.TZDateTime(location, reading.year, reading.month, reading.day,
            reading.hour, reading.minute, reading.second);
  }

  /// Whether the clock here differs from that of the phone at [moment].
  bool differsFromPhone(DateTime moment) =>
      local(moment).timeZoneOffset != moment.toLocal().timeZoneOffset;
}
