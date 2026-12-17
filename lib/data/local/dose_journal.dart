import 'dart:convert';

import 'package:domain/domain.dart';
import 'package:drift/drift.dart';

import 'database.dart';

/// Thrown when a slot already has an effective take on this device.
class DuplicateTakeException implements Exception {
  const DuplicateTakeException(this.slotKey);
  final String slotKey;
  @override
  String toString() => 'This dose is already recorded as taken ($slotKey).';
}

/// The local, offline-first dose journal (spec 5.3). Writes hit SQLite first
/// and are queued for sync; the UI never waits on the network.
class DoseJournal {
  DoseJournal(this._db);
  final AppDatabase _db;

  /// Records an event made on this device. Takes are refused at the storage
  /// layer if the slot already has an effective take (spec 6.4).
  Future<void> recordLocal(DoseEvent event, {required String patientId}) {
    return _db.transaction(() async {
      await _db.into(_db.doseEvents).insert(_toRow(event, patientId));
      await _db
          .into(_db.outbox)
          .insert(OutboxCompanion.insert(eventId: event.id));
      await _applyToActiveTakes(event, local: true);
    });
  }

  /// Merges an event received from the server. Idempotent by event id; a
  /// second device's take is kept, never collapsed (decision 4).
  Future<bool> mergeRemote(DoseEvent event, {required String patientId}) {
    return _db.transaction(() async {
      final known = await (_db.select(
        _db.doseEvents,
      )..where((e) => e.id.equals(event.id))).getSingleOrNull();
      if (known != null) return false;
      await _db.into(_db.doseEvents).insert(_toRow(event, patientId));
      await _applyToActiveTakes(event, local: false);
      return true;
    });
  }

  Future<void> _applyToActiveTakes(
    DoseEvent event, {
    required bool local,
  }) async {
    if (event.recordsTaken) {
      final existing = await (_db.select(
        _db.activeTakes,
      )..where((t) => t.slotKey.equals(event.slotKey))).getSingleOrNull();
      if (existing != null) {
        // Local: refuse (the transaction rolls back the journal insert).
        // Remote: keep both events; the existing take stays active.
        if (local) throw DuplicateTakeException(event.slotKey);
        return;
      }
      // The primary key still enforces one active take if this check races.
      await _db
          .into(_db.activeTakes)
          .insert(
            ActiveTakesCompanion.insert(
              slotKey: event.slotKey,
              eventId: event.id,
            ),
          );
    } else if (event.type == DoseEventType.undone) {
      await (_db.delete(
        _db.activeTakes,
      )..where((t) => t.eventId.equals(event.undoesEventId!))).go();
      // Another device's take for the same slot becomes the active one.
      final state = SlotState.derive(
        await eventsForSlot(event.slotKey),
        now: event.recordedAt,
        windowEnd: event.recordedAt,
      );
      if (state.effectiveTakes.isNotEmpty) {
        await _db
            .into(_db.activeTakes)
            .insert(
              ActiveTakesCompanion.insert(
                slotKey: event.slotKey,
                eventId: state.effectiveTakes.first.id,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
    }
  }

  Future<List<DoseEvent>> eventsForSlot(String slotKey) async {
    final rows =
        await (_db.select(_db.doseEvents)
              ..where((e) => e.slotKey.equals(slotKey))
              ..orderBy([(e) => OrderingTerm.asc(e.recordedAt)]))
            .get();
    return rows.map(_fromRow).toList();
  }

  /// Every event of an item, oldest recorded first.
  Future<List<DoseEvent>> eventsForItem(String itemId) async {
    final rows =
        await (_db.select(_db.doseEvents)
              ..where((e) => e.itemId.equals(itemId))
              ..orderBy([(e) => OrderingTerm.asc(e.recordedAt)]))
            .get();
    return rows.map(_fromRow).toList();
  }

  /// Latest effective take of an item, for the double-dose guard and the
  /// "Last taken" line on as-needed items.
  Future<DateTime?> lastTakenAt(String itemId) async {
    final rows = await (_db.select(
      _db.doseEvents,
    )..where((e) => e.itemId.equals(itemId))).get();
    final events = rows.map(_fromRow).toList();
    final undone = {
      for (final e in events)
        if (e.type == DoseEventType.undone) e.undoesEventId,
    };
    DateTime? last;
    for (final e in events) {
      if (e.recordsTaken &&
          !undone.contains(e.id) &&
          (last == null || e.occurredAt.isAfter(last))) {
        last = e.occurredAt;
      }
    }
    return last;
  }

  /// Whether anything was recorded for [itemId] at or after [since].
  Future<bool> hasEventsSince(String itemId, DateTime since) async {
    final row =
        await (_db.select(_db.doseEvents)
              ..where(
                (e) =>
                    e.itemId.equals(itemId) &
                    e.occurredAt.isBiggerOrEqualValue(since),
              )
              ..limit(1))
            .getSingleOrNull();
    return row != null;
  }

  /// Event ids waiting to be uploaded.
  Future<List<String>> pendingUpload() async =>
      (await _db.select(_db.outbox).get()).map((r) => r.eventId).toList();

  Future<void> markUploaded(Iterable<String> eventIds) =>
      (_db.delete(_db.outbox)..where((o) => o.eventId.isIn(eventIds))).go();

  DoseEventsCompanion _toRow(DoseEvent e, String patientId) =>
      DoseEventsCompanion.insert(
        id: e.id,
        slotKey: e.slotKey,
        itemId: e.itemId,
        patientId: patientId,
        type: typeNames[e.type]!,
        occurredAt: e.occurredAt,
        recordedAt: e.recordedAt,
        deviceId: e.deviceId,
        createdBy: e.createdBy,
        evidenceLevel: Value(
          e.evidence == null ? null : evidenceNames[e.evidence]!,
        ),
        undoesEventId: Value(e.undoesEventId),
        confirmedEarly: Value(e.confirmedEarly),
        verification: Value(jsonEncode(verificationJson(e))),
      );

  /// The event's `verification` object (spec 10.3 step 4: the path used).
  static Map<String, Object?> verificationJson(DoseEvent e) =>
      e.bottleMatched ? const {'bottle': 'label_exact'} : const {};

  /// Whether a stored or server `verification` object records a matched
  /// bottle.
  static bool bottleMatchedIn(Object? verification) =>
      verification is Map && verification['bottle'] != null;

  /// Journal rows waiting to be uploaded, oldest first, so an undo follows
  /// the take it reverses.
  Future<List<DoseEventRow>> pendingRows() async {
    final ids = await pendingUpload();
    if (ids.isEmpty) return const [];
    return (_db.select(_db.doseEvents)
          ..where((e) => e.id.isIn(ids))
          ..orderBy([(e) => OrderingTerm.asc(e.recordedAt)]))
        .get();
  }

  DoseEvent _fromRow(DoseEventRow r) => DoseEvent(
    id: r.id,
    slotKey: r.slotKey,
    itemId: r.itemId,
    type: typeNames.entries.firstWhere((x) => x.value == r.type).key,
    occurredAt: r.occurredAt.toUtc(),
    recordedAt: r.recordedAt.toUtc(),
    deviceId: r.deviceId,
    createdBy: r.createdBy,
    evidence: r.evidenceLevel == null
        ? null
        : evidenceNames.entries
              .firstWhere((x) => x.value == r.evidenceLevel)
              .key,
    undoesEventId: r.undoesEventId,
    confirmedEarly: r.confirmedEarly,
    bottleMatched: bottleMatchedIn(jsonDecode(r.verification)),
  );

  /// Stored and server spellings of event types and evidence levels.
  static const typeNames = {
    DoseEventType.taken: 'taken',
    DoseEventType.unsure: 'unsure',
    DoseEventType.undone: 'undone',
    DoseEventType.skippedIntentionally: 'skipped_intentionally',
    DoseEventType.caregiverRecorded: 'caregiver_recorded',
  };
  static const evidenceNames = {
    EvidenceLevel.observed: 'observed',
    EvidenceLevel.manuallyMatched: 'manually_matched',
    EvidenceLevel.selfReported: 'self_reported',
    EvidenceLevel.caregiverRecorded: 'caregiver_recorded',
  };
}
