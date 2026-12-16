// Spec 12 and decision 10: warn (never block) when this slot is taken or the
// last take was less than half the normal gap ago.
import 'package:domain/domain.dart';
import 'package:test/test.dart';

final from = DateTime.utc(2026, 1, 1);
Schedule daily(List<LocalTime> times) => Schedule(
  itemId: 'a',
  version: 1,
  pattern: SchedulePattern.dailyTimes,
  timeZone: 'America/Toronto',
  effectiveFrom: from,
  times: times,
  lockedPattern: true,
);
final pending = SlotState.derive(
  const [],
  now: from,
  windowEnd: from.add(const Duration(hours: 2)),
);

void main() {
  final onceDaily = daily([const LocalTime(8, 0)]);
  final took = DateTime.utc(2026, 11, 19, 13, 3); // 8:03 AM Toronto

  test('once daily: retry at 3 PM the same day warns', () {
    final w = doubleDoseCheck(
      currentSlot: pending,
      schedule: onceDaily,
      lastTakenAt: took,
      now: took.add(const Duration(hours: 7)),
    );
    expect(w?.lastTakenAt, took);
  });
  test('once daily: next morning at 8:00 does not warn (23h57 later)', () {
    final w = doubleDoseCheck(
      currentSlot: pending,
      schedule: onceDaily,
      lastTakenAt: took,
      now: took.add(const Duration(hours: 23, minutes: 57)),
    );
    expect(w, isNull);
  });
  test(
    'twice daily window is 6 hours',
    () => expect(
      daily([const LocalTime(8, 0), const LocalTime(20, 0)]).doubleDoseWindow,
      const Duration(hours: 6),
    ),
  );
  test('every 8 hours window is 4 hours', () {
    final s = Schedule(
      itemId: 'a',
      version: 1,
      pattern: SchedulePattern.everyNHours,
      timeZone: 'America/Toronto',
      effectiveFrom: from,
      intervalHours: 8,
      times: Schedule.everyNHoursTimes(const LocalTime(8, 0), 8),
    );
    expect(s.doubleDoseWindow, const Duration(hours: 4));
  });
  test('as-needed without a confirmed interval never warns by time', () {
    final s = Schedule(
      itemId: 'p',
      version: 1,
      pattern: SchedulePattern.asNeeded,
      timeZone: 'America/Toronto',
      effectiveFrom: from,
    );
    expect(
      doubleDoseCheck(
        currentSlot: pending,
        schedule: s,
        lastTakenAt: took,
        now: took.add(const Duration(minutes: 5)),
      ),
      isNull,
    );
  });
  test('current slot already taken always warns with its time', () {
    final e = DoseEvent(
      id: 't',
      slotKey: 'k',
      itemId: 'a',
      type: DoseEventType.taken,
      occurredAt: took,
      recordedAt: took,
      deviceId: 'd',
      createdBy: 'mom',
      evidence: EvidenceLevel.selfReported,
    );
    final taken = SlotState.derive(
      [e],
      now: took,
      windowEnd: took.add(const Duration(hours: 2)),
    );
    expect(
      doubleDoseCheck(
        currentSlot: taken,
        schedule: onceDaily,
        lastTakenAt: took,
        now: took.add(const Duration(days: 2)),
      )?.lastTakenAt,
      took,
    );
  });
  test('no history, no warning', () {
    expect(
      doubleDoseCheck(
        currentSlot: pending,
        schedule: onceDaily,
        lastTakenAt: null,
        now: took,
      ),
      isNull,
    );
  });
}
