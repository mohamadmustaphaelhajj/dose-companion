import 'package:domain/domain.dart';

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
    required this.name,
    required this.doses,
    this.lastHeardFrom,
    this.phone,
  });
  final String circleId;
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
  CaregiverService(this._remote);
  final RemoteApi _remote;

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
      return [for (final c in circles) await _person(c, now)];
    } on Exception catch (e) {
      throw OfflineException(e);
    }
  }

  Future<HelpedPerson> _person(String circleId, DateTime now) async {
    final snap = await _remote.circleSnapshot(
      circleId,
      now.toUtc().subtract(const Duration(days: 2)),
    );
    final patient = snap['persons']!.firstWhere((p) => p['role'] == 'patient');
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
      name: patient['display_name']! as String,
      doses: doses,
      lastHeardFrom: heard,
      phone: phone,
    );
  }
}
