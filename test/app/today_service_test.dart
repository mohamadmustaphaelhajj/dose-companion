import 'package:domain/domain.dart';
import 'package:dose_companion/app/today.dart';
import 'package:dose_companion/data/local/care_repository.dart';
import 'package:dose_companion/data/local/database.dart';
import 'package:dose_companion/data/local/dose_journal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

// 2026-12-16 in Toronto (UTC-5).
DateTime toronto(int hour, [int minute = 0]) =>
    DateTime.utc(2026, 12, 16, hour + 5, minute);

void main() {
  late AppDatabase db;
  late CareRepository repo;
  late TodayService service;
  late LocalPatient patient;

  setUp(() async {
    db = memoryDb();
    repo = CareRepository(db);
    service = TodayService(repo, DoseJournal(db));
    patient = await repo.ensurePatient(
      displayName: 'Mom',
      language: 'ar',
      timeZone: testZone,
      now: toronto(6),
    );
  });
  tearDown(() => db.close());

  Future<void> addFictionol({List<LocalTime>? times}) => repo.addItem(
    NewItem(
      displayName: ' Fictionol ',
      strengthText: '10 mg',
      times: times ?? const [LocalTime(8, 0), LocalTime(20, 0)],
    ),
    patient: patient,
    now: toronto(6),
  );

  test('one patient per phone; device id is stable', () async {
    final again = await repo.ensurePatient(
      displayName: 'Other',
      language: 'en',
      timeZone: testZone,
      now: toronto(7),
    );
    expect(again.id, patient.id);
    expect(await repo.deviceId(), await repo.deviceId());
  });

  test('rejects a bad zone, empty name and duplicate times', () async {
    final fresh = CareRepository(memoryDb());
    expect(
      () => fresh.ensurePatient(
        displayName: 'X',
        language: 'en',
        timeZone: 'Mars/Base',
        now: toronto(6),
      ),
      throwsArgumentError,
    );
    expect(
      () => repo.addItem(
        const NewItem(displayName: '  ', times: [LocalTime(8, 0)]),
        patient: patient,
        now: toronto(6),
      ),
      throwsArgumentError,
    );
    expect(
      () => addFictionol(times: const [LocalTime(8, 0), LocalTime(8, 0)]),
      throwsArgumentError,
    );
  });

  test('saved item round-trips into the planner', () async {
    await addFictionol();
    final items = await repo.plannedItems();
    expect(items.single.displayName, 'Fictionol');
    expect(items.single.versions.single.times, const [
      LocalTime(8, 0),
      LocalTime(20, 0),
    ]);
    expect(items.single.versions.single.timeZone, testZone);
    final rows = await repo.itemRows();
    expect(rows.values.single.strengthText, '10 mg');
  });

  test('today lists slots in order with derived status', () async {
    await addFictionol();
    final entries = await service.entries(toronto(9));
    expect(entries.map((e) => e.slot.time), const [
      LocalTime(8, 0),
      LocalTime(20, 0),
    ]);
    expect(entries.map((e) => e.state.status), [
      DoseStatus.pending,
      DoseStatus.pending,
    ]);
    // 2 hours after 08:00 the morning slot is missed (spec 6.9).
    final later = await service.entries(toronto(10, 1));
    expect(later.first.state.status, DoseStatus.missed);
  });

  test('a slot before the item was added is not created', () async {
    await repo.addItem(
      const NewItem(displayName: 'Late', times: [LocalTime(8, 0)]),
      patient: patient,
      now: toronto(12),
    );
    final entries = await service.entries(toronto(13));
    expect(entries.where((e) => e.item.displayName == 'Late'), isEmpty);
  });

  test('take, refuse a second take, undo, take again', () async {
    await addFictionol();
    var morning = (await service.entries(toronto(8, 3))).first;
    expect(await service.checkTake(morning, toronto(8, 3)), isA<TakeOk>());
    await service.recordTaken(morning, toronto(8, 3));

    morning = (await service.entries(toronto(8, 5))).first;
    expect(morning.state.status, DoseStatus.taken);
    expect(morning.state.takenAt, toronto(8, 3));
    expect(
      await service.checkTake(morning, toronto(8, 5)),
      isA<TakeAlreadyRecorded>(),
    );
    expect(
      () => service.recordTaken(morning, toronto(8, 5)),
      throwsA(isA<DuplicateTakeException>()),
    );

    await service.undoTake(morning, toronto(8, 6));
    morning = (await service.entries(toronto(8, 7))).first;
    expect(morning.state.status, DoseStatus.pending);
    await service.recordTaken(morning, toronto(8, 7));
    morning = (await service.entries(toronto(8, 8))).first;
    expect(morning.state.takenAt, toronto(8, 7));
  });

  test('taking the next dose too soon warns, but can proceed', () async {
    await addFictionol();
    final morning = (await service.entries(toronto(9))).first;
    await service.recordTaken(morning, toronto(9));
    // Evening dose at 12:00 is early AND within half the gap (6 h).
    final evening = (await service.entries(toronto(12))).last;
    final check = await service.checkTake(evening, toronto(12));
    expect(check, isA<TakeRecent>());
    expect((check as TakeRecent).lastTakenAt, toronto(9));
    await service.recordTaken(evening, toronto(12), confirmed: true);
    final after = (await service.entries(toronto(12, 1))).last;
    expect(after.state.status, DoseStatus.taken);
  });

  test('taking early asks first', () async {
    await addFictionol();
    final evening = (await service.entries(toronto(18))).last;
    final check = await service.checkTake(evening, toronto(18));
    expect(check, isA<TakeEarly>());
    expect(() => service.recordTaken(evening, toronto(18)), throwsStateError);
    await service.recordTaken(evening, toronto(18), confirmed: true);
    final events = await DoseJournal(db).eventsForSlot(evening.slot.key);
    expect(events.single.confirmedEarly, isTrue);
  });

  test('skip marks the slot skipped; archived items stop', () async {
    await addFictionol();
    final morning = (await service.entries(toronto(8))).first;
    await service.recordSkipped(morning, toronto(8));
    expect(
      (await service.entries(toronto(8, 1))).first.state.status,
      DoseStatus.skipped,
    );
    await repo.archiveItem(morning.slot.itemId, toronto(9));
    final entries = await service.entries(toronto(9, 1));
    // The 08:00 slot stays in history; 20:00 is no longer scheduled.
    expect(entries.map((e) => e.slot.time), const [LocalTime(8, 0)]);
  });

  test('history lists past days newest first with status', () async {
    await addFictionol();
    // Day 1 (Dec 16): take the evening dose only.
    final evening = (await service.entries(toronto(20))).last;
    await service.recordTaken(evening, toronto(20, 2));
    // Look back from Dec 18 08:30 Toronto.
    final now = DateTime.utc(2026, 12, 18, 13, 30);
    final days = await service.history(now, days: 3);
    expect(days.map((d) => d.$1.toString()), ['2026-12-17', '2026-12-16']);
    final dec16 = days.last.$2;
    // Item added at 06:00 on Dec 16: 08:00 was not recorded, 20:00 taken.
    expect(dec16.map((e) => e.state.status), [
      DoseStatus.missed,
      DoseStatus.taken,
    ]);
    expect(days.first.$2.map((e) => e.state.status), [
      DoseStatus.missed,
      DoseStatus.missed,
    ]);
  });

  test('medications lists active items by name with current times', () async {
    await addFictionol();
    await repo.addItem(
      const NewItem(displayName: 'Abcol', times: [LocalTime(9, 0)]),
      patient: patient,
      now: toronto(6),
    );
    var meds = await service.medications(toronto(7));
    expect(meds.map((m) => m.$1.displayName), ['Abcol', 'Fictionol']);
    expect(meds.last.$2.times, const [LocalTime(8, 0), LocalTime(20, 0)]);
    await service.stop(meds.first.$1.id, toronto(7));
    meds = await service.medications(toronto(7, 1));
    expect(meds.map((m) => m.$1.displayName), ['Fictionol']);
  });

  test('a label-locked schedule keeps its doses and spacing', () async {
    final id = await repo.addItem(
      const NewItem(
        displayName: 'Fictionol',
        strengthText: '10 mg',
        times: [LocalTime(8, 0), LocalTime(20, 0)],
        lockedPattern: true,
      ),
      patient: patient,
      now: toronto(6),
    );
    // Moving within the spacing keeps the lock.
    await service.changeTimes(id, const [
      LocalTime(9, 0),
      LocalTime(21, 0),
    ], toronto(7));
    var latest = (await repo.plannedItems()).single.versions.last;
    expect(latest.lockedPattern, isTrue);
    expect(latest.times, const [LocalTime(9, 0), LocalTime(21, 0)]);
    // Adding a dose or squeezing them together is refused.
    expect(
      () => service.changeTimes(id, const [LocalTime(9, 0)], toronto(7, 1)),
      throwsArgumentError,
    );
    expect(
      () => service.changeTimes(id, const [
        LocalTime(9, 0),
        LocalTime(11, 0),
      ], toronto(7, 1)),
      throwsArgumentError,
    );
    latest = (await repo.plannedItems()).single.versions.last;
    expect(latest.version, 2);
  });

  test('every 8 hours from a label keeps its interval', () async {
    final id = await repo.addItem(
      NewItem(
        displayName: 'Fictimycin',
        times: Schedule.everyNHoursTimes(const LocalTime(8, 0), 8),
        repeat: const Repeat.everyNHours(8),
        lockedPattern: true,
      ),
      patient: patient,
      now: toronto(6),
    );
    await service.changeTimes(
      id,
      Schedule.everyNHoursTimes(const LocalTime(7, 0), 8),
      toronto(7),
    );
    final latest = (await repo.plannedItems()).single.versions.last;
    expect(latest.pattern, SchedulePattern.everyNHours);
    expect(latest.intervalHours, 8);
    expect(latest.times, const [
      LocalTime(7, 0),
      LocalTime(15, 0),
      LocalTime(23, 0),
    ]);
  });

  test('changing times before any dose today applies now', () async {
    await addFictionol();
    final id = (await service.medications(toronto(7))).single.$1.id;
    final from = await service.changeTimes(id, const [
      LocalTime(9, 0),
    ], toronto(7));
    expect(from, toronto(7));
    final entries = await service.entries(toronto(7, 1));
    expect(entries.map((e) => e.slot.time), const [LocalTime(9, 0)]);
    final meds = await service.medications(toronto(7, 1));
    expect(meds.single.$2.times, const [LocalTime(9, 0)]);
  });

  test('after a dose today, new times start tomorrow', () async {
    await addFictionol();
    final morning = (await service.entries(toronto(8, 3))).first;
    await service.recordTaken(morning, toronto(8, 3));
    final from = await service.changeTimes(morning.slot.itemId, const [
      LocalTime(10, 0),
      LocalTime(22, 0),
    ], toronto(9));
    // Midnight Dec 17 Toronto.
    expect(from, DateTime.utc(2026, 12, 17, 5));
    // Today keeps the old times, so the morning dose shows once.
    final today = await service.entries(toronto(9, 1));
    expect(today.map((e) => e.slot.time), const [
      LocalTime(8, 0),
      LocalTime(20, 0),
    ]);
    expect(today.first.state.status, DoseStatus.taken);
    final tomorrow = await service.entries(DateTime.utc(2026, 12, 17, 12));
    expect(tomorrow.map((e) => e.slot.time), const [
      LocalTime(10, 0),
      LocalTime(22, 0),
    ]);
  });

  test('weekday medications appear only on their days', () async {
    // Dec 16 2026 is a Wednesday (ISO 3).
    await repo.addItem(
      const NewItem(
        displayName: 'Weekly',
        times: [LocalTime(9, 0)],
        repeat: Repeat.weekdays({1, 3}),
      ),
      patient: patient,
      now: toronto(6),
    );
    expect(
      (await service.entries(toronto(7))).single.item.displayName,
      'Weekly',
    );
    final thursday = DateTime.utc(2026, 12, 17, 12);
    expect(await service.entries(thursday), isEmpty);
    final monday = DateTime.utc(2026, 12, 21, 12);
    expect(await service.entries(monday), hasLength(1));
  });

  test(
    'every N days counts from the first day a time is still ahead',
    () async {
      await repo.addItem(
        const NewItem(
          displayName: 'Morning',
          times: [LocalTime(8, 0)],
          repeat: Repeat.everyNDays(3),
        ),
        patient: patient,
        now: toronto(6),
      );
      // Added at 21:00, after its only time: it starts tomorrow.
      await repo.addItem(
        const NewItem(
          displayName: 'Evening add',
          times: [LocalTime(8, 0)],
          repeat: Repeat.everyNDays(2),
        ),
        patient: patient,
        now: toronto(21),
      );
      Future<List<String>> names(DateTime at) async => [
        for (final e in await service.entries(at)) e.item.displayName,
      ];
      expect(await names(toronto(7)), ['Morning']);
      expect(await names(DateTime.utc(2026, 12, 17, 12)), ['Evening add']);
      expect(await names(DateTime.utc(2026, 12, 18, 12)), isEmpty);
      expect(await names(DateTime.utc(2026, 12, 19, 12)), [
        'Evening add',
        'Morning',
      ]);
    },
  );

  test('priority is saved; changing times keeps the days', () async {
    await repo.addItem(
      const NewItem(
        displayName: 'Weekly',
        times: [LocalTime(9, 0)],
        repeat: Repeat.weekdays({1, 3}),
        priority: Priority.high,
      ),
      patient: patient,
      now: toronto(6),
    );
    final med = (await service.medications(toronto(7))).single;
    expect(med.$1.priority, 'high');
    await service.changeTimes(med.$1.id, const [LocalTime(10, 0)], toronto(7));
    final after = (await service.medications(toronto(7, 1))).single.$2;
    expect(after.pattern, SchedulePattern.weekly);
    expect(after.daysOfWeek, {1, 3});
    expect(after.times, const [LocalTime(10, 0)]);
  });

  test('as needed: no slots, label limits warn, undo reverses', () async {
    await repo.addItem(
      const NewItem(
        displayName: 'Fictiprn',
        times: [],
        repeat: Repeat.asNeeded(minHoursApart: 4, maxPerDay: 2),
      ),
      patient: patient,
      now: toronto(6),
    );
    expect(await service.entries(toronto(7)), isEmpty);
    var prn = (await service.whenNeeded(toronto(7))).single;
    expect(prn.lastTakenAt, isNull);
    expect(service.checkWhenNeeded(prn, toronto(7)), isA<WhenNeededOk>());

    await service.recordWhenNeeded(prn, toronto(10));
    prn = (await service.whenNeeded(toronto(12))).single;
    expect(prn.lastTakenAt, toronto(10));
    final soon = service.checkWhenNeeded(prn, toronto(12));
    expect(soon, isA<WhenNeededTooSoon>());
    expect((soon as WhenNeededTooSoon).hoursApart, 4);
    expect(service.checkWhenNeeded(prn, toronto(14)), isA<WhenNeededOk>());

    // A second take the same day is allowed (unique slot per take).
    await service.recordWhenNeeded(prn, toronto(14));
    prn = (await service.whenNeeded(toronto(20))).single;
    expect(prn.takesToday, [toronto(10), toronto(14)]);
    expect(
      service.checkWhenNeeded(prn, toronto(20)),
      isA<WhenNeededDailyMax>(),
    );

    await service.undoWhenNeeded(prn, toronto(20));
    prn = (await service.whenNeeded(toronto(20, 1))).single;
    expect(prn.takesToday, [toronto(10)]);
    expect(prn.lastTakenAt, toronto(10));

    // Tomorrow starts a new count but still shows the last take.
    final tomorrow = DateTime.utc(2026, 12, 17, 12);
    prn = (await service.whenNeeded(tomorrow)).single;
    expect(prn.takesToday, isEmpty);
    expect(prn.lastTakenAt, toronto(10));
  });

  test('as needed without label limits never warns', () async {
    await repo.addItem(
      const NewItem(displayName: 'Free', times: [], repeat: Repeat.asNeeded()),
      patient: patient,
      now: toronto(6),
    );
    var prn = (await service.whenNeeded(toronto(7))).single;
    await service.recordWhenNeeded(prn, toronto(7));
    prn = (await service.whenNeeded(toronto(7, 5))).single;
    expect(service.checkWhenNeeded(prn, toronto(7, 5)), isA<WhenNeededOk>());
    final med = (await service.medications(toronto(8))).single.$2;
    expect(med.pattern, SchedulePattern.asNeeded);
    expect(med.asNeededMinIntervalHours, isNull);
  });

  test('history lists past as-needed takes at their time', () async {
    await repo.addItem(
      const NewItem(
        displayName: 'Fictiprn',
        times: [],
        repeat: Repeat.asNeeded(),
      ),
      patient: patient,
      now: toronto(6),
    );
    var prn = (await service.whenNeeded(toronto(9))).single;
    await service.recordWhenNeeded(prn, toronto(9, 15));
    prn = (await service.whenNeeded(toronto(21))).single;
    await service.recordWhenNeeded(prn, toronto(21, 40));
    // Today's takes are on Today, not History.
    expect(await service.history(toronto(22)), isEmpty);
    final days = await service.history(DateTime.utc(2026, 12, 17, 15));
    final dec16 = days.single;
    expect(dec16.$1.toString(), '2026-12-16');
    expect(dec16.$2.map((e) => e.slot.time), const [
      LocalTime(9, 15),
      LocalTime(21, 40),
    ]);
    expect(dec16.$2.first.state.status, DoseStatus.taken);
    expect(dec16.$2.first.state.takenAt, toronto(9, 15));
  });
}
