import 'package:domain/domain.dart';
import 'package:dose_companion/app/today.dart';
import 'package:dose_companion/data/local/care_repository.dart';
import 'package:dose_companion/data/local/database.dart';
import 'package:dose_companion/data/local/dose_journal.dart';
import 'package:dose_companion/data/sync/sync_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

DateTime toronto(int day, int hour, [int minute = 0]) =>
    DateTime.utc(2026, 12, day, hour + 5, minute);

void main() {
  late AppDatabase db;
  late CareRepository repo;
  late DoseJournal journal;
  late TodayService today;
  late FakeRemote remote;
  late SyncEngine engine;

  setUp(() {
    db = memoryDb();
    repo = CareRepository(db);
    journal = DoseJournal(db);
    today = TodayService(repo, journal);
    remote = FakeRemote();
    engine = SyncEngine(db, repo, journal, remote);
  });
  tearDown(() => db.close());

  Future<LocalPatient> setUpPatient() => repo.ensurePatient(
    displayName: 'Me',
    language: 'fr',
    timeZone: testZone,
    now: toronto(16, 6),
  );

  Future<String> addItem(LocalPatient p) => repo.addItem(
    const NewItem(displayName: 'Fictionol', times: [LocalTime(8, 0)]),
    patient: p,
    now: toronto(16, 6),
  );

  Future<TodayEntry> entry(DateTime now) async =>
      (await today.entries(now)).single;

  test('does nothing before the phone has a patient', () async {
    final r = await engine.sync(toronto(16, 6));
    expect(r.ok, isTrue);
    expect(remote.signIns, 0);
  });

  test('first sync claims the circle and uploads everything', () async {
    final p = await setUpPatient();
    final itemId = await addItem(p);
    await today.recordTaken(await entry(toronto(16, 8)), toronto(16, 8));

    final r = await engine.sync(toronto(16, 8, 1));
    expect(r.ok, isTrue);
    expect(r.uploaded, 1);
    expect(r.merged, 0);
    expect(remote.claims, ['${p.circleId}/${p.id}']);
    expect(remote.items[itemId]!['circle_id'], p.circleId);
    expect(remote.items[itemId]!['archived_at'], isNull);
    expect(remote.schedules.values.single['times'], ['08:00']);
    final event = remote.events.values.single;
    expect(event['type'], 'taken');
    expect(event['evidence_level'], 'self_reported');
    expect(event['circle_id'], p.circleId);
    expect(await journal.pendingUpload(), isEmpty);
    expect(await engine.lastSyncedAt(), toronto(16, 8, 1));

    // Second run: no new claim, no duplicate events, archive reaches server.
    await repo.archiveItem(itemId, toronto(16, 9));
    final again = await engine.sync(toronto(16, 9, 1));
    expect(again.uploaded, 0);
    expect(remote.claims, hasLength(1));
    expect(remote.events, hasLength(1));
    expect(remote.items[itemId]!['archived_at'], isNotNull);
  });

  test('offline: nothing lost, the next sync catches up', () async {
    final p = await setUpPatient();
    await addItem(p);
    await today.recordTaken(await entry(toronto(16, 8)), toronto(16, 8));
    remote.offline = Exception('no network');

    final r = await engine.sync(toronto(16, 8, 1));
    expect(r.ok, isFalse);
    expect(await journal.pendingUpload(), hasLength(1));
    expect(await engine.lastSyncedAt(), isNull);

    remote.offline = null;
    final later = await engine.sync(toronto(16, 10));
    expect(later.ok, isTrue);
    expect(later.uploaded, 1);
    expect(remote.events, hasLength(1));
  });

  test('an undo uploads after the take it reverses', () async {
    final p = await setUpPatient();
    await addItem(p);
    await today.recordTaken(await entry(toronto(16, 8)), toronto(16, 8));
    await today.undoTake(await entry(toronto(16, 8, 1)), toronto(16, 8, 1));
    await engine.sync(toronto(16, 8, 2));
    final types =
        (remote.events.values.toList()..sort(
              (a, b) => (a['received_at']! as String).compareTo(
                b['received_at']! as String,
              ),
            ))
            .map((e) => e['type']);
    expect(types, ['taken', 'undone']);
  });

  test('a take from another device arrives and is shown', () async {
    final p = await setUpPatient();
    final itemId = await addItem(p);
    await engine.sync(toronto(16, 7));
    final slot = (await entry(toronto(16, 7))).slot;
    remote.addFromElsewhere({
      'id': newId(),
      'circle_id': p.circleId,
      'slot_key': slot.key,
      'item_id': itemId,
      'patient_id': p.id,
      'type': 'caregiver_recorded',
      'occurred_at': toronto(16, 8).toIso8601String(),
      'recorded_at': toronto(16, 8, 5).toIso8601String(),
      'device_id': 'caregiver-phone',
      'evidence_level': 'caregiver_recorded',
      'created_by': 'caregiver-person',
      'undoes_event_id': null,
      'confirmed_early': false,
    });

    final r = await engine.sync(toronto(16, 8, 10));
    expect(r.merged, 1);
    final e = await entry(toronto(16, 8, 10));
    expect(e.state.status, DoseStatus.taken);
    // Pulling again merges nothing (cursor and idempotent merge).
    expect((await engine.sync(toronto(16, 8, 11))).merged, 0);
    // This phone's own uploads coming back are not counted as merges.
    await today.recordSkipped(
      (await today.entries(toronto(16, 8, 12))).single,
      toronto(16, 8, 12),
    );
    expect((await engine.sync(toronto(16, 8, 13))).merged, 0);
  });

  test('an event for an unknown item waits until that item exists', () async {
    final p = await setUpPatient();
    await addItem(p);
    remote.addFromElsewhere({
      'id': newId(),
      'circle_id': p.circleId,
      'slot_key': 'other|v1|2026-12-16|08:00|0',
      'item_id': 'item-added-by-caregiver',
      'patient_id': p.id,
      'type': 'unsure',
      'occurred_at': toronto(16, 8).toIso8601String(),
      'recorded_at': toronto(16, 8).toIso8601String(),
      'device_id': 'caregiver-phone',
      'evidence_level': null,
      'created_by': 'caregiver-person',
      'undoes_event_id': null,
      'confirmed_early': false,
    });
    final r = await engine.sync(toronto(16, 8, 1));
    expect(r.ok, isTrue);
    expect(r.merged, 0);
    // Still waiting: the next pull starts from the same place.
    expect(await remote.eventsSince(p.circleId, null), hasLength(1));
  });

  test('reports reminder health for caregivers', () async {
    final p = await setUpPatient();
    await engine.sync(
      toronto(16, 7),
      health: (notifications: true, exactAlarms: false, batteryOptimized: true),
    );
    final row = remote.health[await repo.deviceId()]!;
    expect(row['person_id'], p.id);
    expect(row['exact_alarms_enabled'], isFalse);
    expect(row['battery_optimized'], isTrue);
  });

  test('a sync requested during another runs once more after it', () async {
    final p = await setUpPatient();
    await addItem(p);
    final first = engine.sync(toronto(16, 7));
    final second = engine.sync(toronto(16, 7));
    expect(identical(await first, await second), isTrue);
    expect(remote.signIns, 2);
  });
}
