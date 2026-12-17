// Storage checks: ported from the pilot's check_storage.py and extended for
// the append-only journal, sync merge and one-take-per-slot (spec 5.3, 6.4).
import 'dart:io';

import 'package:domain/domain.dart';
import 'package:dose_companion/data/local/database.dart';
import 'package:dose_companion/data/local/dose_journal.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

final t0 = DateTime.utc(2026, 11, 19, 13, 3);
const slot = 'item-1|v1|2026-11-19|08:00|0';
var _n = 0;

DoseEvent ev(
  DoseEventType type, {
  String? id,
  String device = 'mom-phone',
  String? undoes,
  String slotKey = slot,
}) {
  final when = t0.add(Duration(seconds: _n++));
  return DoseEvent(
    id: id ?? 'e$_n',
    slotKey: slotKey,
    itemId: 'item-1',
    type: type,
    occurredAt: when,
    recordedAt: when,
    deviceId: device,
    createdBy: 'mom',
    evidence: type == DoseEventType.taken
        ? EvidenceLevel.selfReported
        : type == DoseEventType.caregiverRecorded
        ? EvidenceLevel.caregiverRecorded
        : null,
    undoesEventId: undoes,
  );
}

Future<void> seed(AppDatabase db) async {
  await db
      .into(db.persons)
      .insert(
        PersonsCompanion.insert(
          id: 'mom',
          circleId: 'c1',
          role: 'patient',
          displayName: 'Mom',
          language: 'en',
          timeZone: 'America/Toronto',
          createdAt: t0,
        ),
      );
  await db
      .into(db.items)
      .insert(
        ItemsCompanion.insert(
          id: 'item-1',
          circleId: 'c1',
          patientId: 'mom',
          kind: 'prescription',
          displayName: 'Fictionol',
          verificationMethod: 'label_exact',
          source: 'bottle',
          priority: 'normal',
          createdAt: t0,
          createdZone: 'America/Toronto',
        ),
      );
}

void main() {
  late AppDatabase db;
  late DoseJournal journal;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    journal = DoseJournal(db);
    await seed(db);
  });
  tearDown(() => db.close());

  test(
    'a second local take for the same slot is rejected by storage',
    () async {
      await journal.recordLocal(ev(DoseEventType.taken), patientId: 'mom');
      await expectLater(
        journal.recordLocal(ev(DoseEventType.taken), patientId: 'mom'),
        throwsA(isA<DuplicateTakeException>()),
      );
      expect(
        await journal.eventsForSlot(slot),
        hasLength(1),
        reason: 'rejected write rolled back',
      );
    },
  );

  test(
    'the primary key enforces one active take even without the check',
    () async {
      await journal.recordLocal(
        ev(DoseEventType.taken, id: 'a'),
        patientId: 'mom',
      );
      await journal.mergeRemote(
        ev(DoseEventType.taken, id: 'b', device: 'son-phone'),
        patientId: 'mom',
      );
      await expectLater(
        db
            .into(db.activeTakes)
            .insert(ActiveTakesCompanion.insert(slotKey: slot, eventId: 'b')),
        throwsA(anything),
      );
    },
  );

  test('a bottle check before a take is kept and read back', () async {
    final checked = DoseEvent(
      id: 'checked',
      slotKey: slot,
      itemId: 'item-1',
      type: DoseEventType.taken,
      occurredAt: t0,
      recordedAt: t0,
      deviceId: 'mom-phone',
      createdBy: 'mom',
      evidence: EvidenceLevel.selfReported,
      bottleMatched: true,
    );
    await journal.recordLocal(checked, patientId: 'mom');
    final back = (await journal.eventsForSlot(slot)).single;
    expect(back.bottleMatched, isTrue);
    expect(back.evidence, EvidenceLevel.selfReported);
    final row = (await journal.pendingRows()).single;
    expect(row.verification, '{"bottle":"label_exact"}');
    // Server rows use the same object; an empty one means no check.
    expect(DoseJournal.bottleMatchedIn({'bottle': 'label_exact'}), isTrue);
    expect(DoseJournal.bottleMatchedIn(const <String, Object?>{}), isFalse);
    expect(DoseJournal.bottleMatchedIn(null), isFalse);
  });

  test('unsure is preserved after a later take', () async {
    await journal.recordLocal(ev(DoseEventType.unsure), patientId: 'mom');
    await journal.recordLocal(ev(DoseEventType.taken), patientId: 'mom');
    expect((await journal.eventsForSlot(slot)).map((e) => e.type), [
      DoseEventType.unsure,
      DoseEventType.taken,
    ]);
  });

  test('distinct slots can each be taken', () async {
    await journal.recordLocal(ev(DoseEventType.taken), patientId: 'mom');
    await journal.recordLocal(
      ev(DoseEventType.taken, slotKey: 'item-1|v1|2026-11-19|20:00|0'),
      patientId: 'mom',
    );
    expect(await db.select(db.activeTakes).get(), hasLength(2));
  });

  test('undo frees the slot for a new take', () async {
    await journal.recordLocal(
      ev(DoseEventType.taken, id: 't1'),
      patientId: 'mom',
    );
    await journal.recordLocal(
      ev(DoseEventType.undone, undoes: 't1'),
      patientId: 'mom',
    );
    await journal.recordLocal(
      ev(DoseEventType.taken, id: 't2'),
      patientId: 'mom',
    );
    final events = await journal.eventsForSlot(slot);
    expect(events, hasLength(3), reason: 'history keeps the undone take');
  });

  test('an event for an unknown item is rejected', () async {
    final orphan = DoseEvent(
      id: 'x',
      slotKey: 'nope',
      itemId: 'nope',
      type: DoseEventType.unsure,
      occurredAt: t0,
      recordedAt: t0,
      deviceId: 'd',
      createdBy: 'mom',
    );
    await expectLater(
      journal.recordLocal(orphan, patientId: 'mom'),
      throwsA(anything),
    );
  });

  test('the journal is append-only: no updates', () async {
    await journal.recordLocal(
      ev(DoseEventType.taken, id: 't1'),
      patientId: 'mom',
    );
    await expectLater(
      db.customStatement("UPDATE dose_events SET note = 'x' WHERE id = 't1'"),
      throwsA(anything),
    );
  });

  test('the journal is append-only: no deletes', () async {
    await journal.recordLocal(
      ev(DoseEventType.taken, id: 't1'),
      patientId: 'mom',
    );
    await expectLater(
      db.customStatement("DELETE FROM dose_events WHERE id = 't1'"),
      throwsA(anything),
    );
  });

  test('items cannot be deleted, only archived, and history stays', () async {
    await journal.recordLocal(ev(DoseEventType.taken), patientId: 'mom');
    await expectLater(
      db.customStatement("DELETE FROM items WHERE id = 'item-1'"),
      throwsA(anything),
    );
    await (db.update(db.items)..where((i) => i.id.equals('item-1'))).write(
      ItemsCompanion(archivedAt: Value(t0)),
    );
    expect(await journal.eventsForSlot(slot), hasLength(1));
  });

  test('evidence must match the event type', () async {
    await expectLater(
      db
          .into(db.doseEvents)
          .insert(
            DoseEventsCompanion.insert(
              id: 'bad',
              slotKey: slot,
              itemId: 'item-1',
              patientId: 'mom',
              type: 'unsure',
              occurredAt: t0,
              recordedAt: t0,
              deviceId: 'd',
              createdBy: 'mom',
              evidenceLevel: const Value('observed'),
            ),
          ),
      throwsA(anything),
    );
  });

  test('unknown event types are rejected', () async {
    await expectLater(
      db
          .into(db.doseEvents)
          .insert(
            DoseEventsCompanion.insert(
              id: 'bad',
              slotKey: slot,
              itemId: 'item-1',
              patientId: 'mom',
              type: 'maybe',
              occurredAt: t0,
              recordedAt: t0,
              deviceId: 'd',
              createdBy: 'mom',
            ),
          ),
      throwsA(anything),
    );
  });

  test('directions are limited to 2000 characters', () async {
    await expectLater(
      (db.update(db.items)..where((i) => i.id.equals('item-1'))).write(
        ItemsCompanion(directionsText: Value('x' * 2001)),
      ),
      throwsA(anything),
    );
  });

  group('sync', () {
    test('merging the same remote event twice is idempotent', () async {
      final e = ev(DoseEventType.taken, id: 'r1', device: 'son-phone');
      expect(await journal.mergeRemote(e, patientId: 'mom'), isTrue);
      expect(await journal.mergeRemote(e, patientId: 'mom'), isFalse);
      expect(await journal.eventsForSlot(slot), hasLength(1));
    });

    test(
      'a remote take on an already-taken slot is kept, and both show',
      () async {
        await journal.recordLocal(
          ev(DoseEventType.taken, id: 'mine'),
          patientId: 'mom',
        );
        await journal.mergeRemote(
          ev(DoseEventType.caregiverRecorded, id: 'his', device: 'son-phone'),
          patientId: 'mom',
        );
        final state = SlotState.derive(
          await journal.eventsForSlot(slot),
          now: t0,
          windowEnd: t0,
        );
        expect(state.recordedOnTwoDevices, isTrue);
        expect(state.status, DoseStatus.taken);
      },
    );

    test('after a remote take, a local take is refused', () async {
      await journal.mergeRemote(
        ev(DoseEventType.caregiverRecorded, id: 'his', device: 'son-phone'),
        patientId: 'mom',
      );
      await expectLater(
        journal.recordLocal(ev(DoseEventType.taken), patientId: 'mom'),
        throwsA(isA<DuplicateTakeException>()),
      );
    });

    test('local writes queue for upload; remote merges do not', () async {
      await journal.recordLocal(
        ev(DoseEventType.unsure, id: 'u1'),
        patientId: 'mom',
      );
      await journal.mergeRemote(
        ev(DoseEventType.taken, id: 'r1', device: 'son-phone'),
        patientId: 'mom',
      );
      expect(await journal.pendingUpload(), ['u1']);
      await journal.markUploaded(['u1']);
      expect(await journal.pendingUpload(), isEmpty);
    });
  });

  test('last taken time ignores undone takes', () async {
    await journal.recordLocal(
      ev(DoseEventType.taken, id: 't1'),
      patientId: 'mom',
    );
    final first = await journal.lastTakenAt('item-1');
    await journal.recordLocal(
      ev(DoseEventType.undone, undoes: 't1'),
      patientId: 'mom',
    );
    expect(first, isNotNull);
    expect(await journal.lastTakenAt('item-1'), isNull);
  });

  test('history survives closing and reopening the database file', () async {
    final dir = await Directory.systemTemp.createTemp('dose');
    final file = File('${dir.path}/journal.sqlite');
    var fileDb = AppDatabase(NativeDatabase(file));
    await seed(fileDb);
    await DoseJournal(fileDb)
        .recordLocal(ev(DoseEventType.taken, id: 'keep'), patientId: 'mom');
    await fileDb.close();
    fileDb = AppDatabase(NativeDatabase(file));
    expect((await DoseJournal(fileDb).eventsForSlot(slot)).single.id, 'keep');
    await fileDb.close();
    await dir.delete(recursive: true);
  });
}
