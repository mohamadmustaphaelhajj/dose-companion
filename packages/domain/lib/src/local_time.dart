/// A wall-clock time of day in hours and minutes (no seconds, no zone).
final class LocalTime implements Comparable<LocalTime> {
  const LocalTime(this.hour, this.minute)
    : assert(hour >= 0 && hour < 24),
      assert(minute >= 0 && minute < 60);

  /// Parses `HH:mm`. Throws [FormatException] otherwise.
  factory LocalTime.parse(String text) {
    final match = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(text);
    final h = match == null ? -1 : int.parse(match.group(1)!);
    final m = match == null ? -1 : int.parse(match.group(2)!);
    if (h < 0 || h > 23 || m < 0 || m > 59) {
      throw FormatException('Use HH:mm', text);
    }
    return LocalTime(h, m);
  }

  final int hour;
  final int minute;

  int get minutesOfDay => hour * 60 + minute;

  @override
  int compareTo(LocalTime other) => minutesOfDay - other.minutesOfDay;

  @override
  bool operator ==(Object other) =>
      other is LocalTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => minutesOfDay;

  @override
  String toString() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

/// A calendar date with no time or zone.
final class LocalDate implements Comparable<LocalDate> {
  const LocalDate(this.year, this.month, this.day);

  factory LocalDate.parse(String text) {
    final d = DateTime.parse(text);
    return LocalDate(d.year, d.month, d.day);
  }

  final int year;
  final int month;
  final int day;

  DateTime get _utc => DateTime.utc(year, month, day);

  LocalDate addDays(int days) {
    final d = _utc.add(Duration(days: days));
    return LocalDate(d.year, d.month, d.day);
  }

  int daysUntil(LocalDate other) => other._utc.difference(_utc).inHours ~/ 24;

  /// ISO weekday, Monday = 1 ... Sunday = 7.
  int get weekday => _utc.weekday;

  @override
  int compareTo(LocalDate other) => _utc.compareTo(other._utc);

  bool isBefore(LocalDate other) => compareTo(other) < 0;

  @override
  bool operator ==(Object other) =>
      other is LocalDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
}
