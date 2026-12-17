import 'package:domain/domain.dart';
import 'package:dose_companion/app/today.dart';
import 'package:dose_companion/data/local/care_repository.dart';
import 'package:dose_companion/data/local/database.dart';
import 'package:dose_companion/data/local/dose_journal.dart';
import 'package:dose_companion/reminders/reminder_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

DateTime toronto(int day, int hour, [int minute = 0]) =>
    DateTime.utc(2026, 12, day, hour + 5, minute);

void main() {
  late AppDatabase db;
  late CareRepository repo;
  late TodayService today;
  late FakeNotifications fake;
  late ReminderService service;
  late LocalPatient patient;

  ReminderText text(PlannedReminder r) => (
    title: r.ring ? 'ring' : 'follow',
    body: r.itemNames.join(', '),
    snooze: 'snooze',
    unsure: 'unsure',
    check: 'check',
  );

  setUp(() async {
    db = memoryDb();
    repo = CareRepository(db);
    today = TodayService(repo, DoseJournal(db));
    fake = FakeNotifications();
    service = ReminderService(today, fake);
    patient = await repo.ensurePatient(
      displayName: 'Mom',
      language: 'fr',
      timeZone: testZone,
      now: toronto(16, 6),
    );
  });
  tearDown(() => db.close());

  Future<String> add(String name, List<LocalTime> times) => repo.addItem(
    NewItem(displayName: name, times: times),
    patient: patient,
    now: toronto(16, 6),
  );

  test('plans 7 days of ring + follow-up per dose, grouped by time', () async {
    await add('A', const [LocalTime(8, 0)]);
    await add('B', const [LocalTime(8, 0), LocalTime(20, 0)]);
    final plan = await service.refresh(toronto(16, 7), text);
    // 7 mornings (A+B grouped) and 7 evenings, each ring + one follow-up.
    expect(plan.reminders.length, 28);
    final first = fake.scheduled.first;
    expect(first.$1.at, toronto(16, 8));
    expect(first.$2.body, 'A, B');
    expect(first.$2.title, 'ring');
    expect(fake.scheduled[1].$2.title, 'follow');
    expect(plan.scheduledThrough, isNull);
  });

  test('a taken dose loses its pending reminders at once', () async {
    await add('A', const [LocalTime(8, 0)]);
    await service.refresh(toronto(16, 7), text);
    final firstKeys = fake.scheduled.first.$1.slotKeys;
    final entry = (await today.entries(toronto(16, 7, 55))).single;
    await today.recordTaken(entry, toronto(16, 7, 55), confirmed: true);
    await service.refresh(toronto(16, 7, 56), text);
    expect(
      fake.scheduled.where((s) => s.$1.slotKeys.contains(firstKeys.single)),
      isEmpty,
    );
    expect(fake.scheduled.first.$1.at, toronto(17, 8));
  });

  test('skipped and archived items get no reminders', () async {
    final id = await add('A', const [LocalTime(8, 0)]);
    final entry = (await today.entries(toronto(16, 7))).single;
    await today.recordSkipped(entry, toronto(16, 7));
    await service.refresh(toronto(16, 7, 1), text);
    expect(fake.scheduled.first.$1.at, toronto(17, 8));
    await repo.archiveItem(id, toronto(16, 7, 2));
    await service.refresh(toronto(16, 7, 3), text);
    expect(fake.scheduled, isEmpty);
  });

  test('iOS-style cap keeps the nearest 60 and reports coverage', () async {
    await add('A', const [
      LocalTime(6, 0),
      LocalTime(10, 0),
      LocalTime(14, 0),
      LocalTime(18, 0),
      LocalTime(22, 0),
    ]);
    final plan = await service.refresh(toronto(16, 5), text, cap: 60);
    expect(fake.scheduled.length, 60);
    expect(plan.scheduledThrough, isNotNull);
  });

  group('reminder buttons', () {
    Future<List<String>> ringKeys() async {
      await service.refresh(toronto(16, 7), text);
      return fake.scheduled.first.$1.slotKeys;
    }

    test('payload round-trips the slot keys', () {
      final keys = ['a|v1|2026-12-16|08:00|0', 'b|v1|2026-12-16|08:00|0'];
      expect(ReminderActions.slotKeys(ReminderActions.payload(keys)), keys);
      expect(ReminderActions.slotKeys(null), isEmpty);
    });

    test('"I\'m not sure" records unsure for every dose in it', () async {
      await add('A', const [LocalTime(8, 0)]);
      await add('B', const [LocalTime(8, 0)]);
      final keys = await ringKeys();
      final now = toronto(16, 8, 1);
      final changed = await applyReminderAction(
        today,
        ReminderActions.unsure,
        keys,
        now,
      );
      expect(changed, isTrue);
      final entries = await today.entries(now);
      expect(entries.map((e) => e.state.status), [
        DoseStatus.unsure,
        DoseStatus.unsure,
      ]);
      // Never recorded as taken, and reminders for those doses stop.
      expect(entries.every((e) => e.state.takenAt == null), isTrue);
      await service.refresh(now, text);
      expect(fake.scheduled.first.$1.at, toronto(17, 8));
      // A second tap changes nothing.
      expect(
        await applyReminderAction(today, ReminderActions.unsure, keys, now),
        isFalse,
      );
    });

    test('"I\'m not sure" leaves a taken dose alone', () async {
      await add('A', const [LocalTime(8, 0)]);
      final keys = await ringKeys();
      final entry = (await today.entries(toronto(16, 8))).single;
      await today.recordTaken(entry, toronto(16, 8));
      expect(
        await applyReminderAction(
          today,
          ReminderActions.unsure,
          keys,
          toronto(16, 8, 1),
        ),
        isFalse,
      );
      final after = (await today.entries(toronto(16, 8, 1))).single;
      expect(after.state.status, DoseStatus.taken);
    });

    test('snooze rings again 10 minutes later, follow-up kept', () async {
      await add('A', const [LocalTime(8, 0)]);
      final keys = await ringKeys();
      final now = toronto(16, 8, 2);
      expect(
        await applyReminderAction(today, ReminderActions.snooze, keys, now),
        isTrue,
      );
      final plan = await service.refresh(now, text);
      expect(plan.reminders.take(2).map((r) => (r.at, r.ring)), [
        (toronto(16, 8, 12), true),
        (toronto(16, 8, 30), false),
      ]);
      // The dose itself is still due: snoozing records nothing.
      final entry = (await today.entries(now)).single;
      expect(entry.state.status, DoseStatus.pending);
    });

    test('snooze is not offered past the window end', () async {
      await add('A', const [LocalTime(8, 0)]);
      final keys = await ringKeys();
      expect(
        await applyReminderAction(
          today,
          ReminderActions.snooze,
          keys,
          toronto(16, 9, 55),
        ),
        isFalse,
      );
    });

    test('old snoozes are cleaned up', () async {
      await add('A', const [LocalTime(8, 0)]);
      final keys = await ringKeys();
      await applyReminderAction(
        today,
        ReminderActions.snooze,
        keys,
        toronto(16, 8, 2),
      );
      expect(await repo.snoozes(toronto(16, 8, 5)), hasLength(1));
      expect(await repo.snoozes(toronto(16, 8, 20)), isEmpty);
      expect(await repo.snoozes(toronto(16, 8, 5)), isEmpty);
    });

    test('unknown or stale slot keys are ignored', () async {
      await add('A', const [LocalTime(8, 0)]);
      expect(
        await applyReminderAction(today, ReminderActions.unsure, [
          'nope',
          'missing|v1|2026-12-16|08:00|0',
          'x|v1|not-a-date|08:00|0',
        ], toronto(16, 8)),
        isFalse,
      );
    });
  });
}
