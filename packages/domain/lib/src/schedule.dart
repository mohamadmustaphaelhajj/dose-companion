import 'local_time.dart';
import 'slot.dart';
import 'zones.dart';

/// How a schedule repeats (spec 5.1, plus `everyNDays` from the owner).
enum SchedulePattern { dailyTimes, everyNHours, weekly, everyNDays, asNeeded }

/// One version of an item's schedule. Editing creates a new version; history
/// keeps the version a slot was generated from.
final class Schedule {
  Schedule({
    required this.itemId,
    required this.version,
    required this.pattern,
    required this.timeZone,
    required this.effectiveFrom,
    this.lockedPattern = false,
    List<LocalTime> times = const [],
    this.intervalHours,
    Set<int> daysOfWeek = const {},
    this.everyNDays,
    this.anchorDate,
    this.asNeededMinIntervalHours,
    this.asNeededMaxPerDay,
  }) : times = List.unmodifiable(_sortedTimes(times)),
       daysOfWeek = Set.unmodifiable(daysOfWeek) {
    _validate();
  }

  final String itemId;
  final int version;
  final SchedulePattern pattern;

  /// Time zone saved at creation; travel never moves it silently (spec 6.1).
  final String timeZone;

  /// No slot scheduled before this instant is ever created (spec 6.3).
  final DateTime effectiveFrom;

  /// Label-locked prescription pattern: dose count and spacing cannot be
  /// edited, only anchor times within it (spec 6.8).
  final bool lockedPattern;

  /// Daily clock times. For `everyNHours` this is derived from the first time.
  final List<LocalTime> times;
  final int? intervalHours;

  /// ISO weekdays (Monday = 1) for `weekly`.
  final Set<int> daysOfWeek;
  final int? everyNDays;
  final LocalDate? anchorDate;
  final double? asNeededMinIntervalHours;
  final int? asNeededMaxPerDay;

  static const maxTimesPerDay = 8;

  /// Daily times for an every-N-hours pattern anchored on [first]. N must
  /// divide 24 so the spacing holds across midnight.
  static List<LocalTime> everyNHoursTimes(LocalTime first, int hours) {
    if (hours < 1 || 24 % hours != 0 || 24 ~/ hours > maxTimesPerDay) {
      throw ArgumentError.value(
        hours,
        'hours',
        'must divide 24 into at most $maxTimesPerDay doses',
      );
    }
    return [
      for (var k = 0; k < 24 ~/ hours; k++)
        LocalTime(((first.minutesOfDay ~/ 60) + k * hours) % 24, first.minute),
    ];
  }

  /// Minimum gap between consecutive doses that a locked daily pattern allows:
  /// half the even spacing (twice daily: 6 h; three times: 4 h; four: 3 h).
  /// Null when the pattern has no spacing constraint.
  Duration? get minimumSpacing => lockedPattern
      ? lockedSpacing(pattern, times.length, intervalHours: intervalHours)
      : null;

  /// The spacing a label-locked [pattern] with [doses] a day enforces.
  static Duration? lockedSpacing(
    SchedulePattern pattern,
    int doses, {
    int? intervalHours,
  }) => switch (pattern) {
    SchedulePattern.everyNHours => Duration(hours: intervalHours!),
    SchedulePattern.dailyTimes ||
    SchedulePattern.weekly ||
    SchedulePattern.everyNDays =>
      doses > 1 ? Duration(minutes: 24 * 60 ~/ doses ~/ 2) : null,
    SchedulePattern.asNeeded => null,
  };

  /// The gap the double-dose guard treats as "too soon": half the normal gap
  /// between doses (decision 10). Null for as-needed items without a confirmed
  /// minimum interval, which only show the last time taken.
  Duration? get doubleDoseWindow => switch (pattern) {
    SchedulePattern.dailyTimes ||
    SchedulePattern.weekly => Duration(minutes: 24 * 60 ~/ times.length ~/ 2),
    SchedulePattern.everyNHours => Duration(minutes: intervalHours! * 60 ~/ 2),
    SchedulePattern.everyNDays => Duration(hours: everyNDays! * 24 ~/ 2),
    SchedulePattern.asNeeded =>
      asNeededMinIntervalHours == null
          ? null
          : Duration(minutes: (asNeededMinIntervalHours! * 60).round()),
  };

  /// Whether this schedule has doses on [date].
  bool occursOn(LocalDate date) => switch (pattern) {
    SchedulePattern.dailyTimes || SchedulePattern.everyNHours => true,
    SchedulePattern.weekly => daysOfWeek.contains(date.weekday),
    SchedulePattern.everyNDays =>
      anchorDate!.daysUntil(date) % everyNDays! == 0 &&
          !date.isBefore(anchorDate!),
    SchedulePattern.asNeeded => false,
  };

  /// Slots on local [date], excluding any before [effectiveFrom].
  List<DoseSlot> slotsOn(LocalDate date) {
    if (!occursOn(date)) return const [];
    final result = <DoseSlot>[];
    for (final time in times) {
      final at = Zones.instantOf(date, time, timeZone);
      if (at.isBefore(effectiveFrom)) continue;
      result.add(
        DoseSlot(
          itemId: itemId,
          scheduleVersion: version,
          date: date,
          time: time,
          scheduledAt: at,
        ),
      );
    }
    return result;
  }

  /// Checks proposed anchor [candidate] times against the locked spacing.
  /// Returns null when valid, or the smallest violating gap.
  Duration? spacingViolation(List<LocalTime> candidate) {
    final minimum = minimumSpacing;
    return minimum == null ? null : gapBelow(candidate, minimum);
  }

  /// The smallest gap between consecutive [times] (around midnight too) that
  /// is shorter than [minimum], or null when every gap is long enough.
  static Duration? gapBelow(List<LocalTime> times, Duration minimum) {
    if (times.length < 2) return null;
    final sorted = _sortedTimes(times);
    Duration? worst;
    for (var i = 0; i < sorted.length; i++) {
      final a = sorted[i];
      final b = sorted[(i + 1) % sorted.length];
      var gap = b.minutesOfDay - a.minutesOfDay;
      if (gap <= 0) gap += 24 * 60;
      final d = Duration(minutes: gap);
      if (d < minimum && (worst == null || d < worst)) worst = d;
    }
    return worst;
  }

  void _validate() {
    if (version < 1) throw ArgumentError.value(version, 'version');
    if (!Zones.isValid(timeZone)) {
      throw ArgumentError.value(timeZone, 'timeZone');
    }
    if (!effectiveFrom.isUtc) throw ArgumentError('effectiveFrom must be UTC');
    if (pattern == SchedulePattern.asNeeded) {
      if (times.isNotEmpty) {
        throw ArgumentError('As-needed items have no fixed times.');
      }
      return;
    }
    if (times.isEmpty || times.length > maxTimesPerDay) {
      throw ArgumentError('Choose between 1 and $maxTimesPerDay daily times.');
    }
    if (times.toSet().length != times.length) {
      throw ArgumentError('Each daily time must be different.');
    }
    switch (pattern) {
      case SchedulePattern.everyNHours:
        final n = intervalHours;
        if (n == null ||
            _sortedTimes(everyNHoursTimes(times.first, n)).toString() !=
                times.toString()) {
          throw ArgumentError('Every-N-hours times must follow the interval.');
        }
      case SchedulePattern.weekly:
        if (daysOfWeek.isEmpty || daysOfWeek.any((d) => d < 1 || d > 7)) {
          throw ArgumentError('Choose at least one weekday.');
        }
      case SchedulePattern.everyNDays:
        if ((everyNDays ?? 0) < 2 || anchorDate == null) {
          throw ArgumentError(
            'Every-N-days needs N of 2 or more and a start date.',
          );
        }
      case SchedulePattern.dailyTimes || SchedulePattern.asNeeded:
        break;
    }
    if (spacingViolation(times) != null) {
      throw ArgumentError(
        'These times are closer together than the label allows.',
      );
    }
  }

  static List<LocalTime> _sortedTimes(List<LocalTime> times) =>
      [...times]..sort();
}
