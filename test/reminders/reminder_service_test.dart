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

  ReminderText text(PlannedReminder r) =>
      (title: r.ring ? 'ring' : 'follow', body: r.itemNames.join(', '));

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
    expect(first.$2, (title: 'ring', body: 'A, B'));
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
}
