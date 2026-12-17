import 'dart:convert';

import 'package:drift/drift.dart';

import '../local/care_repository.dart';
import '../local/database.dart';
import '../local/dose_journal.dart';
import 'remote_api.dart';
import 'server_rows.dart';

/// What this phone reports so caregivers can see whether it can remind.
typedef DeviceHealthReport = ({
  bool notifications,
  bool exactAlarms,
  bool batteryOptimized,
});

/// Outcome of one sync run.
final class SyncResult {
  const SyncResult({
    this.uploaded = 0,
    this.merged = 0,
    this.itemsChanged = false,
    this.error,
  });
  final int uploaded;

  /// Medications or schedules arrived from the server (for example added by
  /// a family member). Reminders need re-planning.
  final bool itemsChanged;

  /// Events from other devices added to this phone's journal. When above
  /// zero, reminders need re-planning.
  final int merged;

  /// Set when the run stopped early (offline, server refused). Local data is
  /// untouched and the next run retries.
  final Object? error;
  bool get ok => error == null;
}

/// Offline-first sync for a patient's phone (spec 5.3). Every write is
/// already in SQLite; this pushes what the server lacks and pulls events
/// from other devices. Safe to run any time and to repeat.
class SyncEngine {
  SyncEngine(this._db, this._repo, this._journal, this._remote);
  final AppDatabase _db;
  final CareRepository _repo;
  final DoseJournal _journal;
  final RemoteApi _remote;

  static const _claimedKey = 'sync:claimed_person';
  static const _nameKey = 'sync:name';
  static const _cursorKey = 'sync:events_cursor';
  static const lastSyncedKey = 'sync:last_synced_at';

  Future<SyncResult>? _running;
  var _again = false;

  /// Runs a sync, or joins the one in progress and runs once more after it,
  /// so a change made during a sync is not missed.
  Future<SyncResult> sync(DateTime now, {DeviceHealthReport? health}) {
    if (_running != null) {
      _again = true;
      return _running!;
    }
    final run = _loop(now, health);
    _running = run;
    return run.whenComplete(() => _running = null);
  }

  Future<SyncResult> _loop(DateTime now, DeviceHealthReport? health) async {
    var result = await _once(now, health);
    while (_again && result.ok) {
      _again = false;
      result = await _once(now, health);
    }
    _again = false;
    return result;
  }

  Future<SyncResult> _once(DateTime now, DeviceHealthReport? health) async {
    var uploaded = 0;
    var merged = 0;
    var itemsChanged = false;
    try {
      final patient = await _db
          .select(_db.persons)
          .get()
          .then((rows) => rows.where((p) => p.role == 'patient').firstOrNull);
      if (patient == null) return const SyncResult();
      final userId = await _remote.signIn();
      if (await _setting(_claimedKey) != patient.id) {
        await _remote.claimCircle(
          circleId: patient.circleId,
          personId: patient.id,
          displayName: patient.displayName,
          language: patient.language,
          timeZone: patient.timeZone,
        );
        await (_db.update(_db.persons)..where((p) => p.id.equals(patient.id)))
            .write(PersonsCompanion(authUserId: Value(userId)));
        await _put(_claimedKey, patient.id);
        await _put(_nameKey, patient.displayName);
      }
      if (await _setting(_nameKey) != patient.displayName) {
        await _remote.updateMyName(patient.id, patient.displayName);
        await _put(_nameKey, patient.displayName);
      }

      // Items and schedules are few. Pull first: medications a family
      // member added, and archives, reach this phone. Then push what the
      // server lacks.
      final server = await _remote.itemsAndSchedules(patient.circleId);
      final serverItems = {
        for (final r in server['items']!) r['id']! as String: r,
      };
      final serverSchedules = {
        for (final r in server['schedules']!) r['id']! as String,
      };
      var local = {for (final i in await _db.select(_db.items).get()) i.id: i};
      for (final r in serverItems.values) {
        final mine = local[r['id']];
        if (mine == null) {
          await _db.into(_db.items).insert(_itemFrom(r));
          itemsChanged = true;
        } else {
          if (mine.archivedAt == null && r['archived_at'] != null) {
            await (_db.update(
              _db.items,
            )..where((i) => i.id.equals(mine.id))).write(
              ItemsCompanion(
                archivedAt: Value(DateTime.parse(r['archived_at']! as String)),
              ),
            );
            itemsChanged = true;
          }
          // Bottle check turned on or off elsewhere: the later change wins.
          final theirs = _seconds(_time(r['verification_updated_at']));
          final ours = _seconds(mine.verificationUpdatedAt);
          if (theirs != null && (ours == null || theirs.isAfter(ours))) {
            await (_db.update(
              _db.items,
            )..where((i) => i.id.equals(mine.id))).write(
              ItemsCompanion(
                verificationMethod: Value(r['verification_method']! as String),
                verificationParams: Value(
                  jsonEncode(r['verification_params'] ?? const {}),
                ),
                verificationUpdatedAt: Value(theirs),
              ),
            );
            itemsChanged = true;
          }
        }
      }
      final localScheduleIds = {
        for (final s in await _db.select(_db.schedules).get()) s.id,
      };
      for (final r in server['schedules']!) {
        if (localScheduleIds.contains(r['id'])) continue;
        await _db.into(_db.schedules).insert(_scheduleFrom(r));
        itemsChanged = true;
      }
      local = {for (final i in await _db.select(_db.items).get()) i.id: i};

      final toPush = [
        for (final i in local.values)
          if (!serverItems.containsKey(i.id) ||
              (i.archivedAt != null &&
                  serverItems[i.id]!['archived_at'] == null) ||
              _newerHere(
                i.verificationUpdatedAt,
                serverItems[i.id]!['verification_updated_at'],
              ))
            _itemJson(i),
      ];
      if (toPush.isNotEmpty) await _remote.upsertItems(toPush);
      final circleOf = {for (final i in local.values) i.id: i.circleId};
      final schedules = [
        for (final s in await _db.select(_db.schedules).get())
          if (!serverSchedules.contains(s.id)) s,
      ];
      if (schedules.isNotEmpty) {
        await _remote.insertSchedules([
          for (final s in schedules) _scheduleJson(s, circleOf[s.itemId]!),
        ]);
      }

      final pending = await _journal.pendingRows();
      if (pending.isNotEmpty) {
        await _remote.insertEvents([
          for (final e in pending) _eventJson(e, circleOf[e.itemId]!),
        ]);
        await _journal.markUploaded(pending.map((e) => e.id));
        uploaded = pending.length;
      }

      merged = await _pull(patient.circleId, patient.id, circleOf.keys.toSet());

      if (health != null) {
        await _remote.reportHealth({
          'device_id': await _repo.deviceId(),
          'circle_id': patient.circleId,
          'person_id': patient.id,
          'notifications_enabled': health.notifications,
          'exact_alarms_enabled': health.exactAlarms,
          'battery_optimized': health.batteryOptimized,
          'reported_at': now.toUtc().toIso8601String(),
        });
      }
      await _put(lastSyncedKey, now.toUtc().toIso8601String());
      return SyncResult(
        uploaded: uploaded,
        merged: merged,
        itemsChanged: itemsChanged,
      );
    } catch (e) {
      return SyncResult(
        uploaded: uploaded,
        merged: merged,
        itemsChanged: itemsChanged,
        error: e,
      );
    }
  }

  /// Pulls events recorded elsewhere. Stops before an event for an item this
  /// phone does not have yet, so it is fetched again once items sync down.
  Future<int> _pull(
    String circleId,
    String patientId,
    Set<String> items,
  ) async {
    var merged = 0;
    while (true) {
      final cursor = DateTime.tryParse(await _setting(_cursorKey) ?? '');
      final rows = await _remote.eventsSince(circleId, cursor);
      if (rows.isEmpty) return merged;
      for (final row in rows) {
        if (!items.contains(row['item_id'])) return merged;
        if (await _journal.mergeRemote(
          ServerRows.event(row),
          patientId: patientId,
        )) {
          merged++;
        }
        await _put(_cursorKey, row['received_at']! as String);
      }
      if (rows.length < 500) return merged;
    }
  }

  /// When this phone last finished a sync, or null if never.
  Future<DateTime?> lastSyncedAt() async =>
      DateTime.tryParse(await _setting(lastSyncedKey) ?? '');

  Future<String?> _setting(String key) async => (await (_db.select(
    _db.localSettings,
  )..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<void> _put(String key, String value) => _db
      .into(_db.localSettings)
      .insertOnConflictUpdate(
        LocalSettingsCompanion.insert(key: key, value: value),
      );

  static String _utc(DateTime t) => t.toUtc().toIso8601String();

  static DateTime? _time(Object? v) =>
      v == null ? null : DateTime.parse(v as String).toUtc();

  static ItemsCompanion _itemFrom(Map<String, Object?> r) =>
      ItemsCompanion.insert(
        id: r['id']! as String,
        circleId: r['circle_id']! as String,
        patientId: r['patient_id']! as String,
        kind: r['kind']! as String,
        displayName: r['display_name']! as String,
        strengthText: Value(r['strength_text'] as String?),
        strengthValue: Value(r['strength_value']?.toString()),
        strengthUnit: Value(r['strength_unit'] as String?),
        form: Value(r['form'] as String?),
        quantityPerDoseText: Value(r['quantity_per_dose_text'] as String?),
        directionsText: Value(r['directions_text'] as String?),
        din: Value(r['din'] as String?),
        aliases: Value(jsonEncode(r['aliases'] ?? const [])),
        verificationMethod: r['verification_method']! as String,
        verificationParams: Value(
          jsonEncode(r['verification_params'] ?? const {}),
        ),
        verificationUpdatedAt: Value(_time(r['verification_updated_at'])),
        source: r['source']! as String,
        priority: r['priority']! as String,
        archivedAt: Value(_time(r['archived_at'])),
        createdAt: _time(r['created_at'])!,
        createdZone: r['created_zone']! as String,
      );

  static SchedulesCompanion _scheduleFrom(Map<String, Object?> r) =>
      SchedulesCompanion.insert(
        id: r['id']! as String,
        itemId: r['item_id']! as String,
        version: r['version']! as int,
        pattern: r['pattern']! as String,
        lockedPattern: r['locked_pattern']! as bool,
        times: jsonEncode([
          for (final t in (r['times'] as List? ?? const []))
            (t as String).substring(0, 5),
        ]),
        intervalHours: Value(r['interval_hours'] as int?),
        daysOfWeek: Value(jsonEncode(r['days_of_week'] ?? const [])),
        everyNDays: Value(r['every_n_days'] as int?),
        anchorDate: Value(r['anchor_date'] as String?),
        asNeededMinIntervalHours: Value(
          (r['as_needed_min_interval_hours'] as num?)?.toDouble(),
        ),
        asNeededMaxPerDay: Value(r['as_needed_max_per_day'] as int?),
        timeZone: r['time_zone']! as String,
        effectiveFrom: _time(r['effective_from'])!,
      );

  /// A local change the server hasn't seen: later than the server's, or the
  /// server has none.
  static bool _newerHere(DateTime? ours, Object? theirs) {
    final mine = _seconds(ours);
    if (mine == null) return false;
    final server = _seconds(_time(theirs));
    return server == null || mine.isAfter(server);
  }

  /// The phone's database keeps whole seconds, so compare at that precision.
  static DateTime? _seconds(DateTime? t) => t == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(
          t.millisecondsSinceEpoch ~/ 1000 * 1000,
          isUtc: true,
        );

  static Map<String, Object?> _itemJson(ItemRow i) => {
    'id': i.id,
    'circle_id': i.circleId,
    'patient_id': i.patientId,
    'kind': i.kind,
    'display_name': i.displayName,
    'strength_text': i.strengthText,
    'strength_value': i.strengthValue,
    'strength_unit': i.strengthUnit,
    'form': i.form,
    'quantity_per_dose_text': i.quantityPerDoseText,
    'directions_text': i.directionsText,
    'din': i.din,
    'aliases': jsonDecode(i.aliases),
    'verification_method': i.verificationMethod,
    'verification_params': jsonDecode(i.verificationParams),
    'verification_updated_at': i.verificationUpdatedAt == null
        ? null
        : _utc(i.verificationUpdatedAt!),
    'source': i.source,
    'priority': i.priority,
    'archived_at': i.archivedAt == null ? null : _utc(i.archivedAt!),
    'created_at': _utc(i.createdAt),
    'created_zone': i.createdZone,
  };

  static Map<String, Object?> _scheduleJson(ScheduleRow s, String circleId) => {
    'id': s.id,
    'circle_id': circleId,
    'item_id': s.itemId,
    'version': s.version,
    'pattern': s.pattern,
    'locked_pattern': s.lockedPattern,
    'times': jsonDecode(s.times),
    'interval_hours': s.intervalHours,
    'days_of_week': jsonDecode(s.daysOfWeek),
    'every_n_days': s.everyNDays,
    'anchor_date': s.anchorDate,
    'as_needed_min_interval_hours': s.asNeededMinIntervalHours,
    'as_needed_max_per_day': s.asNeededMaxPerDay,
    'time_zone': s.timeZone,
    'effective_from': _utc(s.effectiveFrom),
  };

  static Map<String, Object?> _eventJson(DoseEventRow e, String circleId) => {
    'id': e.id,
    'circle_id': circleId,
    'slot_key': e.slotKey,
    'item_id': e.itemId,
    'patient_id': e.patientId,
    'type': e.type,
    'occurred_at': _utc(e.occurredAt),
    'recorded_at': _utc(e.recordedAt),
    'device_id': e.deviceId,
    'evidence_level': e.evidenceLevel,
    'verification': jsonDecode(e.verification),
    'note': e.note,
    'created_by': e.createdBy,
    'undoes_event_id': e.undoesEventId,
    'confirmed_early': e.confirmedEarly,
  };
}
