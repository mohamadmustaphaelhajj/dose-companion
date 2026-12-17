import 'package:domain/domain.dart';

import '../data/local/care_repository.dart'
    show CareRepository, NewItem, bottleCheckMethod, newId;
import '../data/sync/remote_api.dart';
import '../data/sync/server_rows.dart';
import 'family.dart' show OfflineException;

/// Why a code was not accepted (spec 4.2 edge cases).
enum JoinError {
  invalidCode,
  codeAlreadyUsed,
  codeExpired,
  tooManyAttempts,
  alreadyAMember,
  offline,
}

/// The dose already has a take; a second one is refused.
class AlreadyTakenException implements Exception {
  const AlreadyTakenException();
}

class JoinException implements Exception {
  const JoinException(this.error);
  final JoinError error;
  @override
  String toString() => 'Join failed: $error';
}

/// One dose of the person a caregiver helps.
final class HelpedDose {
  const HelpedDose({
    required this.slot,
    required this.itemName,
    required this.state,
  });
  final DoseSlot slot;
  final String itemName;
  final SlotState state;
}

/// A medication of the person a caregiver helps.
/// A medication in use, as a family member sees it. [checkMethod] is what
/// the bottle check matches when on (null: nothing to match, so no switch);
/// [checkOn] whether it is on now.
typedef HelpedMedication = ({
  String id,
  String name,
  String? strength,
  String? checkMethod,
  bool checkOn,
});

/// Today for the person a caregiver helps, as the server knows it.
final class HelpedPerson {
  const HelpedPerson({
    required this.circleId,
    required this.patientId,
    required this.myPersonId,
    required this.name,
    required this.timeZone,
    required this.doses,
    this.medications = const [],
    this.whenNeeded = const [],
    this.lastHeardFrom,
    this.phone,
  });
  final String circleId;
  final String patientId;

  /// This phone's caregiver record in that circle.
  final String myPersonId;
  final String name;

  /// The patient's IANA zone: new schedules use it, not this phone's.
  final String timeZone;
  final List<HelpedDose> doses;

  /// Medications still in use.
  final List<HelpedMedication> medications;

  /// As-needed medications with today's takes (patient's day), by name.
  final List<({String name, List<DateTime> takes})> whenNeeded;

  /// When the patient's phone last reported in. Shown so stale data is never
  /// mistaken for certainty (spec 5.3).
  final DateTime? lastHeardFrom;

  /// What their phone last said about delivering reminders (spec 7.3), or
  /// null before its first report.
  final PhoneHealth? phone;

  /// Default caregiver "late" threshold (spec 6.9, 13).
  static const lateAfter = Duration(minutes: 30);

  /// Doses due by [now] and how many of them are taken.
  ({int taken, int due}) takenOfDue(DateTime now) {
    final due = doses.where((d) => !d.slot.scheduledAt.isAfter(now));
    return (
      taken: due.where((d) => d.state.status == DoseStatus.taken).length,
      due: due.length,
    );
  }

  /// Doses still not recorded [lateAfter] past their time. Skipped and
  /// "not sure" doses were answered, so they are not late.
  List<HelpedDose> late(DateTime now) => [
    for (final d in doses)
      if ((d.state.status == DoseStatus.pending ||
              d.state.status == DoseStatus.missed) &&
          !now.isBefore(d.slot.scheduledAt.add(lateAfter)))
        d,
  ];

  /// True when the phone has not reported since the earliest late dose was
  /// due, so "late" may only mean "offline" (spec 13 no_confirmation).
  bool phoneQuietSince(DateTime t) =>
      lastHeardFrom == null || lastHeardFrom!.isBefore(t);
}

/// "Mom's phone: notifications ✓, alarms ✓, battery ✓" (spec 7.3).
typedef PhoneHealth = ({bool notifications, bool exactAlarms, bool battery});

/// A family member's side (spec 4.2, 13): join with a code, then see the
/// person they help. Code-only sign-in for now (owner decision 2026-12-17;
/// email sign-in later); reads straight from the server and needs the
/// internet.
class CaregiverService {
  CaregiverService(this._remote, this._deviceId);
  final RemoteApi _remote;
  final Future<String> Function() _deviceId;

  /// Accepts "abcd efgh", "ABCD-EFGH" and similar.
  static String normalizeCode(String input) =>
      input.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');

  Future<void> join({
    required String code,
    required String displayName,
    required String language,
    required String timeZone,
  }) async {
    final Map<String, Object?> result;
    try {
      await _remote.signIn();
      result = await _remote.redeemInvite(
        code: normalizeCode(code),
        displayName: displayName.trim(),
        language: language,
        timeZone: timeZone,
      );
    } catch (_) {
      throw const JoinException(JoinError.offline);
    }
    final error = result['error'];
    if (error == null) return;
    throw JoinException(switch (error) {
      'code_already_used' => JoinError.codeAlreadyUsed,
      'code_expired' => JoinError.codeExpired,
      'too_many_attempts' => JoinError.tooManyAttempts,
      'already_a_member' => JoinError.alreadyAMember,
      _ => JoinError.invalidCode,
    });
  }

  /// Everyone this phone's account helps, with today's doses.
  Future<List<HelpedPerson>> helped(DateTime now) async {
    try {
      final user = await _remote.signIn();
      final circles = await _remote.caregiverCircles(user);
      return [for (final c in circles) await _person(c, user, now)];
    } on Exception catch (e) {
      throw OfflineException(e);
    }
  }

  /// Records a dose as given or seen by this caregiver (spec 4.3, evidence
  /// `caregiver_recorded`). Refused when the dose is already taken. The
  /// patient's phone picks it up on its next sync and stops reminding.
  Future<void> recordTaken(
    HelpedPerson person,
    HelpedDose dose,
    DateTime now,
  ) async {
    final refusal = checkNewRecord(
      current: dose.state,
      type: DoseEventType.caregiverRecorded,
      scheduledAt: dose.slot.scheduledAt,
      now: now,
      explicitAction: true,
      confirmedEarly: true,
    );
    if (refusal == Refusal.alreadyTaken) {
      throw const AlreadyTakenException();
    }
    if (refusal != null) throw StateError('Refused: $refusal');
    final utc = now.toUtc().toIso8601String();
    try {
      await _remote.insertEvents([
        {
          'id': newId(),
          'circle_id': person.circleId,
          'slot_key': dose.slot.key,
          'item_id': dose.slot.itemId,
          'patient_id': person.patientId,
          'type': 'caregiver_recorded',
          'occurred_at': utc,
          'recorded_at': utc,
          'device_id': await _deviceId(),
          'evidence_level': 'caregiver_recorded',
          'verification': <String, Object?>{},
          'note': null,
          'created_by': person.myPersonId,
          'undoes_event_id': null,
          'confirmed_early': now.isBefore(dose.slot.scheduledAt),
        },
      ]);
    } on Exception catch (e) {
      throw OfflineException(e);
    }
  }

  /// Adds a medication with daily times for the person helped (spec 4.3).
  /// Their phone picks it up on its next sync and starts reminding.
  Future<void> addItem(HelpedPerson person, NewItem item, DateTime now) async {
    final name = item.displayName.trim();
    if (name.isEmpty) throw ArgumentError('A name is required.');
    final strength = item.strengthText?.trim();
    final itemId = newId();
    final utc = now.toUtc();
    // Same rules as the phone, in the patient's zone.
    final schedule = item.repeat.firstSchedule(
      itemId: itemId,
      timeZone: person.timeZone,
      now: now,
      times: item.times,
      locked: item.lockedPattern,
    );
    try {
      await _remote.upsertItems([
        {
          'id': itemId,
          'circle_id': person.circleId,
          'patient_id': person.patientId,
          'kind': item.kind,
          'display_name': name,
          'strength_text': strength == null || strength.isEmpty
              ? null
              : strength,
          'aliases': item.aliases,
          'verification_method': item.verificationMethod,
          'verification_params': item.verificationParams,
          'source': 'other',
          'priority': item.priority.name,
          'directions_text': item.directionsText,
          'din': item.din,
          'archived_at': null,
          'created_at': utc.toIso8601String(),
          'created_zone': person.timeZone,
        },
      ]);
      await _remote.insertSchedules([
        {
          'id': newId(),
          'circle_id': person.circleId,
          'item_id': itemId,
          'version': 1,
          'pattern': CareRepository.patternNames[schedule.pattern],
          'locked_pattern': schedule.lockedPattern,
          'times': [for (final t in schedule.times) t.toString()],
          'interval_hours': schedule.intervalHours,
          'days_of_week': schedule.daysOfWeek.toList()..sort(),
          'every_n_days': schedule.everyNDays,
          'anchor_date': schedule.anchorDate?.toString(),
          'as_needed_min_interval_hours': schedule.asNeededMinIntervalHours,
          'as_needed_max_per_day': schedule.asNeededMaxPerDay,
          'time_zone': person.timeZone,
          'effective_from': utc.toIso8601String(),
        },
      ]);
    } on Exception catch (e) {
      throw OfflineException(e);
    }
  }

  /// Stops a medication: no new doses from now; history stays.
  Future<void> stop(String itemId, DateTime now) async {
    try {
      await _remote.archiveItem(itemId, now);
    } on Exception catch (e) {
      throw OfflineException(e);
    }
  }

  static HelpedMedication _medication(Map<String, Object?> i) {
    final params = i['verification_params'];
    final tokens = params is Map && params['tokens'] is List
        ? [for (final t in params['tokens'] as List) '$t']
        : const <String>[];
    final method = i['verification_method'] as String?;
    return (
      id: i['id']! as String,
      name: i['display_name']! as String,
      strength: i['strength_text'] as String?,
      checkMethod: bottleCheckMethod(
        kind: i['kind'] as String? ?? 'other',
        strengthText: i['strength_text'] as String?,
        tokens: tokens,
      ),
      checkOn: method != null && method != 'none',
    );
  }

  /// Turns the bottle check on or off for a medication of the person helped
  /// (spec 8). Their phone takes it on its next sync; the later change wins.
  Future<void> setBottleCheck(
    HelpedMedication medication,
    bool on,
    DateTime now,
  ) async {
    final method = on ? medication.checkMethod : 'none';
    if (method == null) throw ArgumentError('Nothing on the label to match.');
    // Whole seconds, as the phone's database keeps them.
    final at = DateTime.fromMillisecondsSinceEpoch(
      now.millisecondsSinceEpoch ~/ 1000 * 1000,
      isUtc: true,
    );
    try {
      await _remote.setItemVerification(medication.id, method, at);
    } on Exception catch (e) {
      throw OfflineException(e);
    }
  }

  Future<HelpedPerson> _person(
    String circleId,
    String userId,
    DateTime now,
  ) async {
    final snap = await _remote.circleSnapshot(
      circleId,
      now.toUtc().subtract(const Duration(days: 2)),
    );
    final patient = snap['persons']!.firstWhere((p) => p['role'] == 'patient');
    final me = snap['persons']!.firstWhere(
      (p) =>
          p['auth_user_id'] == userId &&
          p['role'] == 'caregiver' &&
          p['removed_at'] == null,
    );
    final items = ServerRows.plannedItems(snap['items']!, snap['schedules']!);
    final events = [for (final e in snap['events']!) ServerRows.event(e)];
    final doses = [
      for (final (slot, item) in slotsForDay(items, now))
        _dose(slot, item, events, now),
    ];
    final undone = {
      for (final e in events)
        if (e.type == DoseEventType.undone) e.undoesEventId,
    };
    final zone = patient['time_zone']! as String;
    final midnight = Zones.instantOf(
      Zones.dateOf(now, zone),
      const LocalTime(0, 0),
      zone,
    );
    final whenNeeded = <({String name, List<DateTime> takes})>[
      for (final item in items)
        if (item.versions.last.pattern == SchedulePattern.asNeeded &&
            item.archivedAt == null)
          (
            name: item.displayName,
            takes: [
              for (final e in events)
                if (e.itemId == item.itemId &&
                    e.recordsTaken &&
                    !undone.contains(e.id) &&
                    !e.occurredAt.isBefore(midnight))
                  e.occurredAt,
            ]..sort(),
          ),
    ]..sort((a, b) => a.name.compareTo(b.name));
    DateTime? heard;
    PhoneHealth? phone;
    for (final h in snap['health']!) {
      final t = DateTime.tryParse(h['reported_at'] as String? ?? '');
      if (t != null && (heard == null || t.isAfter(heard))) {
        heard = t.toUtc();
        phone = (
          notifications: h['notifications_enabled'] == true,
          exactAlarms: h['exact_alarms_enabled'] == true,
          battery: h['battery_optimized'] == false,
        );
      }
    }
    return HelpedPerson(
      circleId: circleId,
      patientId: patient['id']! as String,
      myPersonId: me['id']! as String,
      name: patient['display_name']! as String,
      timeZone: patient['time_zone']! as String,
      medications: [
        for (final i in snap['items']!)
          if (i['archived_at'] == null) _medication(i),
      ]..sort((a, b) => a.name.compareTo(b.name)),
      doses: doses,
      whenNeeded: whenNeeded,
      lastHeardFrom: heard,
      phone: phone,
    );
  }

  static HelpedDose _dose(
    DoseSlot slot,
    PlannedItem item,
    List<DoseEvent> events,
    DateTime now,
  ) {
    final slotEvents = events.where((e) => e.slotKey == slot.key).toList()
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    return HelpedDose(
      slot: slot,
      itemName: item.displayName,
      state: SlotState.derive(
        slotEvents,
        now: now,
        windowEnd: item.expiresAt(slot),
      ),
    );
  }

  /// The [days] days before today for someone this phone helps, newest
  /// first, each day in time order (spec 13 caregiver History).
  Future<List<(LocalDate, List<HelpedDose>)>> history(
    String circleId,
    DateTime now, {
    int days = 7,
  }) async {
    final Map<String, List<Map<String, Object?>>> snap;
    try {
      await _remote.signIn();
      snap = await _remote.circleSnapshot(
        circleId,
        now.toUtc().subtract(Duration(days: days + 2)),
      );
    } on Exception catch (e) {
      throw OfflineException(e);
    }
    final items = ServerRows.plannedItems(snap['items']!, snap['schedules']!);
    final events = [for (final e in snap['events']!) ServerRows.event(e)];
    final byDate = <LocalDate, List<HelpedDose>>{};
    for (final item in items) {
      final today = Zones.dateOf(now, item.versions.last.timeZone);
      for (var d = 1; d <= days; d++) {
        final date = today.addDays(-d);
        for (final slot in item.slotsOn(date)) {
          (byDate[date] ??= []).add(_dose(slot, item, events, now));
        }
      }
    }
    final dates = byDate.keys.toList()..sort((a, b) => b.compareTo(a));
    return [
      for (final date in dates)
        (
          date,
          byDate[date]!..sort((a, b) {
            final byTime = a.slot.scheduledAt.compareTo(b.slot.scheduledAt);
            return byTime != 0 ? byTime : a.itemName.compareTo(b.itemName);
          }),
        ),
    ];
  }
}
