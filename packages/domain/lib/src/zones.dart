import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'local_time.dart';

/// Time-zone conversion for schedules. Call [Zones.init] once at startup.
abstract final class Zones {
  static bool _ready = false;

  static void init() {
    if (_ready) return;
    tzdata.initializeTimeZones();
    _ready = true;
  }

  /// The instant a local date and time occurs in [zoneId].
  ///
  /// A time that does not exist (spring-forward gap) moves forward through the
  /// gap. A time that occurs twice (fall-back overlap) resolves to its first
  /// occurrence: one dose, not two (decision C1).
  static DateTime instantOf(LocalDate date, LocalTime time, String zoneId) {
    init();
    final location = _location(zoneId);
    return tz.TZDateTime(
      location,
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    ).toUtc();
  }

  /// The local calendar date of [instant] in [zoneId].
  static LocalDate dateOf(DateTime instant, String zoneId) {
    init();
    final local = tz.TZDateTime.from(instant, _location(zoneId));
    return LocalDate(local.year, local.month, local.day);
  }

  /// The local clock time of [instant] in [zoneId].
  static LocalTime timeOf(DateTime instant, String zoneId) {
    init();
    final local = tz.TZDateTime.from(instant, _location(zoneId));
    return LocalTime(local.hour, local.minute);
  }

  static tz.Location _location(String zoneId) =>
      zoneId == 'UTC' ? tz.UTC : tz.getLocation(zoneId);

  static bool isValid(String zoneId) {
    init();
    try {
      _location(zoneId);
      return true;
    } on tz.LocationNotFoundException {
      return false;
    }
  }
}
