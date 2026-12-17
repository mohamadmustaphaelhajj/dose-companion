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

  test(
    'a medication a family member added arrives with its schedule',
    () async {
      final p = await setUpPatient();
      await engine.sync(toronto(16, 6));
      remote.items['fam-item'] = {
        'id': 'fam-item',
        'circle_id': p.circleId,
        'patient_id': p.id,
        'kind': 'prescription',
        'display_name': 'Fictiomab',
        'strength_text': '5 mg',
        'strength_value': null,
        'strength_unit': null,
        'form': null,
        'quantity_per_dose_text': null,
        'directions_text': null,
        'din': null,
        'aliases': <String>[],
        'verification_method': 'none',
        'verification_params': <String, Object?>{},
        'source': 'other',
        'priority': 'normal',
        'archived_at': null,
        'created_at': '2026-12-16T11:30:00Z',
        'created_zone': testZone,
      };
      remote.schedules['fam-sched'] = {
        'id': 'fam-sched',
        'circle_id': p.circleId,
        'item_id': 'fam-item',
        'version': 1,
        'pattern': 'daily_times',
        'locked_pattern': false,
        'times': ['09:00:00'],
        'interval_hours': null,
        'days_of_week': <int>[],
        'every_n_days': null,
        'anchor_date': null,
        'as_needed_min_interval_hours': null,
        'as_needed_max_per_day': null,
        'time_zone': testZone,
        'effective_from': '2026-12-16T11:30:00Z',
      };

      final r = await engine.sync(toronto(16, 7));
      expect(r.ok, isTrue);
      expect(r.itemsChanged, isTrue);
      final e = await entry(toronto(16, 7));
      expect(e.item.displayName, 'Fictiomab');
      expect(e.slot.time, const LocalTime(9, 0));
      // Nothing new on the next run, and the item is not pushed back.
      expect((await engine.sync(toronto(16, 7, 1))).itemsChanged, isFalse);

      // Archived by the family member: archived here too.
      remote.items['fam-item'] = {
        ...remote.items['fam-item']!,
        'archived_at': '2026-12-16T12:10:00Z',
      };
      expect((await engine.sync(toronto(16, 7, 15))).itemsChanged, isTrue);
      expect(await today.entries(toronto(16, 7, 15)), isEmpty);
    },
  );
}
