// Ported from the pilot's CoreChecks (scheduling half) and extended per
// spec 6 and Appendix C.
import 'package:domain/domain.dart';
import 'package:test/test.dart';

const toronto = 'America/Toronto';
final enrolled = DateTime.utc(2026, 11, 19, 13);

Schedule daily(
  String id,
  List<LocalTime> times, {
  String zone = toronto,
  DateTime? from,
  bool locked = false,
  int version = 1,
}) => Schedule(
  itemId: id,
  version: version,
  pattern: SchedulePattern.dailyTimes,
  timeZone: zone,
  effectiveFrom: from ?? enrolled,
  times: times,
  lockedPattern: locked,
);

PlannedItem item(
  String id,
  List<Schedule> versions, {
  String name = 'Example',
  DateTime? archivedAt,
}) => PlannedItem(
  itemId: id,
  displayName: name,
  versions: versions,
  archivedAt: archivedAt,
);

const noon = LocalTime(12, 0);
const eight = LocalTime(8, 0);
const eightPm = LocalTime(20, 0);

void main() {
  group('daily slots', () {
    final a = item('a', [
      daily('a', [eightPm, noon]),
    ]);

    test('are sorted by time', () {
      final slots = slotsForDay([a], DateTime.utc(2026, 11, 19, 17, 5));
      expect(slots.map((s) => s.$1.time), [noon, eightPm]);
    });
    test('Toronto noon uses the schedule offset', () {
      final slots = slotsForDay([a], DateTime.utc(2026, 11, 19, 17, 5));
      expect(slots.first.$1.scheduledAt, DateTime.utc(2026, 11, 19, 17));
    });
    test('local midnight creates new identities', () {
      final today = slotsForDay([a], DateTime.utc(2026, 11, 19, 17, 5));
      final tomorrow = slotsForDay([a], DateTime.utc(2026, 11, 20, 5));
      expect(tomorrow.first.$1.date, const LocalDate(2026, 11, 20));
      expect(tomorrow.first.$1.key, isNot(today.first.$1.key));
    });
    test('pre-enrollment doses are excluded on the first day', () {
      final late = item('late', [
        daily('late', [noon, eightPm], from: DateTime.utc(2026, 11, 19, 19)),
      ]);
      final slots = slotsForDay([late], DateTime.utc(2026, 11, 19, 19, 5));
      expect(slots.map((s) => s.$1.time), [eightPm]);
    });
    test('clock rollback before enrollment cannot invent doses', () {
      expect(slotsForDay([a], DateTime.utc(2026, 11, 18, 17)), isEmpty);
    });
    test('archived items create no new slots', () {
      final archived = item('x', [
        daily('x', [noon]),
      ], archivedAt: enrolled);
      expect(slotsForDay([archived], DateTime.utc(2026, 11, 20, 17)), isEmpty);
    });
    test('archived items keep slots from before archiving', () {
      final archived = item('x', [
        daily('x', [noon, eightPm]),
      ], archivedAt: DateTime.utc(2026, 11, 20, 18));
      expect(
        archived.slotsOn(const LocalDate(2026, 11, 20)).map((s) => s.time),
        [noon],
      );
    });
    test('same-time items sort by name, then key', () {
      final b = item('b', [
        daily('b', [noon]),
      ], name: 'Zinc');
      final c = item('c', [
        daily('c', [noon]),
      ], name: 'Aspirin');
      final slots = slotsForDay([b, c], DateTime.utc(2026, 11, 19, 17, 5));
      expect(slots.map((s) => s.$2.displayName), ['Aspirin', 'Zinc']);
    });
    test('same-name items have distinct identities', () {
      final b = item('b', [
        daily('b', [noon]),
      ]);
      final keys = slotsForDay([
        a,
        b,
      ], DateTime.utc(2026, 11, 19, 17, 5)).map((s) => s.$1.key).toSet();
      expect(keys.length, 3);
    });
  });

  group('validation', () {
    test(
      'duplicate times are rejected',
      () => expect(() => daily('d', [noon, noon]), throwsArgumentError),
    );
    test(
      'an empty schedule is rejected',
      () => expect(() => daily('e', []), throwsArgumentError),
    );
    test('more than 8 times are rejected', () {
      expect(
        () => daily('m', [for (var h = 0; h < 9; h++) LocalTime(h, 0)]),
        throwsArgumentError,
      );
    });
    test(
      'an unknown time zone is rejected',
      () => expect(
        () => daily('z', [noon], zone: 'Mars/Base'),
        throwsArgumentError,
      ),
    );
    test('LocalTime.parse rejects seconds and junk', () {
      expect(() => LocalTime.parse('12:00:01'), throwsFormatException);
      expect(() => LocalTime.parse('25:00'), throwsFormatException);
      expect(LocalTime.parse('08:05'), const LocalTime(8, 5));
    });
  });

  group('time zones and daylight saving', () {
    test('each schedule keeps its own local date', () {
      final a = item('a', [
        daily('a', [eightPm, noon]),
      ]);
      final utc = item('utc', [
        daily('utc', [noon], zone: 'UTC'),
      ]);
      final slots = slotsForDay([a, utc], DateTime.utc(2026, 11, 20, 0, 30));
      expect(
        slots.any(
          (s) =>
              s.$1.itemId == 'utc' &&
              s.$1.date == const LocalDate(2026, 11, 20),
        ),
        isTrue,
      );
      expect(
        slots.any(
          (s) =>
              s.$1.itemId == 'a' && s.$1.date == const LocalDate(2026, 11, 19),
        ),
        isTrue,
      );
    });
    test('the saved zone does not drift with travel', () {
      // A Toronto 8:00 dose stays at 13:00 UTC whatever zone the phone is in.
      final a = item('a', [
        daily('a', [eight], from: DateTime.utc(2026, 1, 1)),
      ]);
      expect(
        a.slotsOn(const LocalDate(2026, 12, 1)).single.scheduledAt,
        DateTime.utc(2026, 12, 1, 13),
      );
    });
    test('spring-forward missing time moves forward through the gap', () {
      final s = item('s', [
        daily('s', [const LocalTime(2, 30)], from: DateTime.utc(2026, 1, 1)),
      ]);
      expect(
        s.slotsOn(const LocalDate(2026, 3, 8)).single.scheduledAt,
        DateTime.utc(2026, 3, 8, 7, 30),
      );
    });
    test('fall-back repeated hour yields one dose (decision C1)', () {
      final f = item('f', [
        daily('f', [const LocalTime(1, 30)], from: DateTime.utc(2026, 1, 1)),
      ]);
      final slots = f.slotsOn(const LocalDate(2026, 11, 1));
      expect(slots, hasLength(1));
      expect(slots.single.scheduledAt, DateTime.utc(2026, 11, 1, 5, 30));
      expect(slots.single.key, endsWith('|0'));
    });
    test('"I have moved" creates a new version in the new zone', () {
      final v1 = daily('t', [eight], from: DateTime.utc(2026, 1, 1));
      final v2 = daily(
        't',
        [eight],
        zone: 'Europe/Istanbul',
        from: DateTime.utc(2026, 6, 1),
        version: 2,
      );
      final t = item('t', [v1, v2]);
      expect(
        t.slotsOn(const LocalDate(2026, 5, 31)).single.scheduledAt,
        DateTime.utc(2026, 5, 31, 12),
      );
      final after = t.slotsOn(const LocalDate(2026, 6, 2)).single;
      expect(after.scheduledAt, DateTime.utc(2026, 6, 2, 5));
      expect(after.key, contains('|v2|'));
    });
  });

  group('versions', () {
    test('a new version takes over from its effective instant', () {
      final v1 = daily('v', [eight, eightPm], from: DateTime.utc(2026, 1, 1));
      final v2 = daily(
        'v',
        [const LocalTime(9, 0)],
        from: DateTime.utc(2026, 3, 2, 15),
        version: 2,
      );
      final slots = item('v', [v2, v1]).slotsOn(const LocalDate(2026, 3, 2));
      expect(slots.map((s) => s.key).toSet(), {'v|v1|2026-03-02|08:00|0'});
    });
  });

  group('other patterns', () {
    test('every 8 hours from 08:00 gives 08:00, 16:00, 00:00', () {
      final s = Schedule(
        itemId: 'e',
        version: 1,
        pattern: SchedulePattern.everyNHours,
        timeZone: toronto,
        effectiveFrom: enrolled,
        intervalHours: 8,
        lockedPattern: true,
        times: Schedule.everyNHoursTimes(eight, 8),
      );
      expect(s.times, [const LocalTime(0, 0), eight, const LocalTime(16, 0)]);
    });
    test('every 5 hours is rejected (does not divide the day)', () {
      expect(() => Schedule.everyNHoursTimes(eight, 5), throwsArgumentError);
    });
    test('weekly occurs only on chosen weekdays', () {
      final s = Schedule(
        itemId: 'w',
        version: 1,
        pattern: SchedulePattern.weekly,
        timeZone: toronto,
        effectiveFrom: enrolled,
        times: [eight],
        daysOfWeek: {1, 4},
      );
      expect(s.occursOn(const LocalDate(2026, 11, 23)), isTrue); // Monday
      expect(s.occursOn(const LocalDate(2026, 11, 24)), isFalse);
      expect(s.occursOn(const LocalDate(2026, 11, 26)), isTrue); // Thursday
    });
    test('every 3 days counts from the start date', () {
      final s = Schedule(
        itemId: 'n',
        version: 1,
        pattern: SchedulePattern.everyNDays,
        timeZone: toronto,
        effectiveFrom: enrolled,
        times: [eight],
        everyNDays: 3,
        anchorDate: const LocalDate(2026, 11, 20),
      );
      expect(s.occursOn(const LocalDate(2026, 11, 20)), isTrue);
      expect(s.occursOn(const LocalDate(2026, 11, 22)), isFalse);
      expect(s.occursOn(const LocalDate(2026, 11, 23)), isTrue);
      expect(s.occursOn(const LocalDate(2026, 11, 17)), isFalse);
    });
    test('as-needed items have no slots', () {
      final s = Schedule(
        itemId: 'p',
        version: 1,
        pattern: SchedulePattern.asNeeded,
        timeZone: toronto,
        effectiveFrom: enrolled,
        asNeededMinIntervalHours: 4,
        asNeededMaxPerDay: 3,
      );
      expect(s.slotsOn(const LocalDate(2026, 11, 20)), isEmpty);
    });
  });

  group('locked pattern spacing', () {
    final twice = daily('l', [eight, eightPm], locked: true);
    test(
      'twice daily needs at least 6 hours between doses',
      () => expect(twice.minimumSpacing, const Duration(hours: 6)),
    );
    test('anchors 2 hours apart are rejected', () {
      expect(
        twice.spacingViolation([eight, const LocalTime(10, 0)]),
        const Duration(hours: 2),
      );
    });
    test('anchors moved within the pattern are allowed', () {
      expect(
        twice.spacingViolation([
          const LocalTime(7, 0),
          const LocalTime(19, 30),
        ]),
        isNull,
      );
    });
    test('spacing wraps across midnight', () {
      expect(
        twice.spacingViolation([const LocalTime(23, 0), const LocalTime(2, 0)]),
        const Duration(hours: 3),
      );
    });
    test('a locked schedule cannot be created with bad spacing', () {
      expect(
        () => daily('l2', [eight, const LocalTime(9, 0)], locked: true),
        throwsArgumentError,
      );
    });
    test('vitamins (unlocked) are free-form', () {
      expect(
        daily('v', [
          eight,
          const LocalTime(9, 0),
        ]).spacingViolation([eight, const LocalTime(9, 0)]),
        isNull,
      );
    });
  });

  group('reminder window', () {
    test('ends at the next dose or after 2 hours', () {
      final w = item('w', [
        daily(
          'w',
          [noon, const LocalTime(12, 30)],
          zone: 'UTC',
          from: DateTime.utc(2026, 11, 19),
        ),
      ]);
      final slots = w.slotsOn(const LocalDate(2026, 11, 19));
      expect(w.expiresAt(slots[0]), DateTime.utc(2026, 11, 19, 12, 30));
      expect(w.expiresAt(slots[1]), DateTime.utc(2026, 11, 19, 14, 30));
    });
    test('respects the next dose across midnight', () {
      final m = item('m', [
        daily(
          'm',
          [const LocalTime(23, 50), const LocalTime(0, 10)],
          zone: 'UTC',
          from: DateTime.utc(2026, 11, 19),
        ),
      ]);
      final late = m.slotsOn(const LocalDate(2026, 11, 19)).last;
      expect(m.expiresAt(late), DateTime.utc(2026, 11, 20, 0, 10));
    });
  });

  group('locked spacing before a schedule exists', () {
    test('half the even gap for N a day; the interval for every N hours', () {
      expect(
        Schedule.lockedSpacing(SchedulePattern.dailyTimes, 2),
        const Duration(hours: 6),
      );
      expect(
        Schedule.lockedSpacing(SchedulePattern.dailyTimes, 4),
        const Duration(hours: 3),
      );
      expect(Schedule.lockedSpacing(SchedulePattern.dailyTimes, 1), isNull);
      expect(
        Schedule.lockedSpacing(
          SchedulePattern.everyNHours,
          3,
          intervalHours: 8,
        ),
        const Duration(hours: 8),
      );
    });

    test('gapBelow finds the tightest gap, including across midnight', () {
      const six = Duration(hours: 6);
      expect(
        Schedule.gapBelow(const [LocalTime(8, 0), LocalTime(20, 0)], six),
        isNull,
      );
      expect(
        Schedule.gapBelow(const [LocalTime(8, 0), LocalTime(11, 0)], six),
        const Duration(hours: 3),
      );
      expect(
        Schedule.gapBelow(const [LocalTime(22, 0), LocalTime(1, 0)], six),
        const Duration(hours: 3),
      );
    });
  });
}
