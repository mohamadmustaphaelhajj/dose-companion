import 'package:domain/domain.dart';
import 'package:test/test.dart';

final t8 = DateTime.utc(2026, 12, 17, 13); // 08:00 Toronto

ReminderSlot slot(
  String name, {
  DateTime? at,
  Duration window = const Duration(hours: 2),
  Priority priority = Priority.normal,
  DateTime? snoozedUntil,
}) {
  final s = at ?? t8;
  return ReminderSlot(
    slotKey: '$name|${s.toIso8601String()}',
    itemName: name,
    scheduledAt: s,
    expiresAt: s.add(window),
    priority: priority,
    snoozedUntil: snoozedUntil,
  );
}

void main() {
  test('normal: ring at the time, one follow-up 30 min later', () {
    final plan = planReminders([
      slot('A'),
    ], now: t8.subtract(const Duration(hours: 1)));
    expect(plan.reminders.map((r) => (r.at, r.ring)), [
      (t8, true),
      (t8.add(const Duration(minutes: 30)), false),
    ]);
    expect(plan.scheduledThrough, isNull);
  });

  test('high priority: 4 deliveries 10 min apart', () {
    final plan = planReminders([slot('A', priority: Priority.high)], now: t8);
    expect(plan.reminders.length, 4);
    expect(plan.reminders.where((r) => r.ring).length, 1);
    expect(plan.reminders.last.at, t8.add(const Duration(minutes: 30)));
  });

  test('follow-ups never reach the window end', () {
    final plan = planReminders([
      slot('A', window: const Duration(minutes: 30)),
    ], now: t8);
    expect(plan.reminders.single.ring, isTrue);
  });

  test('past deliveries are dropped, remaining follow-up kept', () {
    final plan = planReminders([
      slot('A'),
    ], now: t8.add(const Duration(minutes: 5)));
    expect(plan.reminders.single.ring, isFalse);
    expect(plan.reminders.single.at, t8.add(const Duration(minutes: 30)));
  });

  test('same-time doses share one notification, names sorted', () {
    final plan = planReminders([slot('Zeta'), slot('Alpha')], now: t8);
    final ring = plan.reminders.first;
    expect(ring.itemNames, ['Alpha', 'Zeta']);
    expect(ring.slotKeys.length, 2);
    expect(plan.reminders.length, 2);
  });

  test('ids are stable and distinct for ring vs follow-up', () {
    final a = PlannedReminder(
      at: t8,
      ring: true,
      slotKeys: const ['x'],
      itemNames: const ['A'],
    );
    final b = PlannedReminder(
      at: t8,
      ring: false,
      slotKeys: const ['x'],
      itemNames: const ['A'],
    );
    expect(a.id, isNot(b.id));
    expect(
      a.id,
      PlannedReminder(
        at: t8,
        ring: true,
        slotKeys: const [],
        itemNames: const [],
      ).id,
    );
    expect(a.id, lessThan(1 << 31));
  });

  test('cap keeps the nearest and reports scheduled-through', () {
    final slots = [
      for (var d = 0; d < 40; d++) slot('A', at: t8.add(Duration(days: d))),
    ];
    final plan = planReminders(slots, now: t8, cap: 60);
    expect(plan.reminders.length, 60);
    expect(plan.reminders.first.at, t8);
    // 30 days fully covered (2 deliveries each); day 31 is cut.
    expect(
      plan.reminders.last.at,
      t8.add(const Duration(days: 29, minutes: 30)),
    );
    expect(plan.scheduledThrough, isNotNull);
    expect(
      plan.scheduledThrough!.isBefore(t8.add(const Duration(days: 30))),
      isTrue,
    );
    expect(plan.scheduledThrough!.isAfter(plan.reminders.last.at), isTrue);
  });

  group('snooze', () {
    final now = t8.add(const Duration(minutes: 2));
    final until = now.add(ReminderPolicy.snoozeLength);

    test('rings again at the snooze time; earlier follow-ups wait', () {
      final plan = planReminders([
        slot('A', priority: Priority.high, snoozedUntil: until),
      ], now: now);
      expect(plan.reminders.map((r) => (r.at, r.ring)), [
        (until, true),
        (t8.add(const Duration(minutes: 20)), false),
        (t8.add(const Duration(minutes: 30)), false),
      ]);
    });

    test('normal priority keeps its later follow-up', () {
      final plan = planReminders([slot('A', snoozedUntil: until)], now: now);
      expect(plan.reminders.map((r) => (r.at, r.ring)), [
        (until, true),
        (t8.add(const Duration(minutes: 30)), false),
      ]);
    });

    test('a snooze that has passed changes nothing', () {
      final later = t8.add(const Duration(minutes: 20));
      final plan = planReminders([slot('A', snoozedUntil: until)], now: later);
      expect(plan.reminders.map((r) => (r.at, r.ring)), [
        (t8.add(const Duration(minutes: 30)), false),
      ]);
    });

    test('a snooze at or past the window end is ignored', () {
      final plan = planReminders([
        slot(
          'A',
          window: const Duration(minutes: 10),
          snoozedUntil: t8.add(const Duration(minutes: 10)),
        ),
      ], now: now);
      expect(plan.reminders, isEmpty);
    });

    test('a snoozed dose joins others due at the same instant', () {
      final plan = planReminders([
        slot('B', snoozedUntil: until),
        slot('A', at: until),
      ], now: now);
      expect(plan.reminders.first.itemNames, ['A', 'B']);
      expect(plan.reminders.first.ring, isTrue);
    });
  });
}
