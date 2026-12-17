import 'package:domain/domain.dart';

import '../data/local/care_repository.dart' show newId;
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

/// Today for the person a caregiver helps, as the server knows it.
final class HelpedPerson {
  const HelpedPerson({
    required this.circleId,
    required this.patientId,
    required this.myPersonId,
    required this.name,
    required this.doses,
    this.lastHeardFrom,
    this.phone,
  });
  final String circleId;
  final String patientId;

  /// This phone's caregiver record in that circle.
  final String myPersonId;
  final String name;
  final List<HelpedDose> doses;

  /// When the patient's phone last reported in. Shown so stale data is never
  /// mistaken for certainty (spec 5.3).
  final DateTime? lastHeardFrom;

  /// What their phone last said about delivering reminders (spec 7.3), or
  /// null before its first report.
  final PhoneHealth? phone;
}

/// "Mom's phone: notifications ✓, alarms ✓, battery ✓" (spec 7.3).
typedef PhoneHealth = ({bool notifications, bool exactAlarms, bool battery});

/// A family member's side (spec 4.2, 13): join with a code, then see the
/// person they help. Code-only sign-in for now (owner decision pending on
/// email sign-in); reads straight from the server and needs the internet.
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
    final doses = <HelpedDose>[];
    for (final (slot, item) in slotsForDay(items, now)) {
      final slotEvents = events.where((e) => e.slotKey == slot.key).toList()
        ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
      doses.add(
        HelpedDose(
          slot: slot,
          itemName: item.displayName,
          state: SlotState.derive(
            slotEvents,
            now: now,
            windowEnd: item.expiresAt(slot),
          ),
        ),
      );
    }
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
      doses: doses,
      lastHeardFrom: heard,
      phone: phone,
    );
  }
}
