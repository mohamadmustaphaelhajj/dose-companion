import '../data/local/care_repository.dart';
import '../data/sync/remote_api.dart';
import '../data/sync/sync_engine.dart';

/// Someone who can see this patient's doses.
final class FamilyMember {
  const FamilyMember({required this.personId, required this.name});
  final String personId;
  final String name;
}

/// Thrown when the family screen needs the server and cannot reach it.
class OfflineException implements Exception {
  const OfflineException([this.cause]);
  final Object? cause;
  @override
  String toString() => 'Offline: $cause';
}

/// Who can see the patient's doses, and inviting or removing family
/// (spec 4.2). These actions need the network; doses never do.
class FamilyService {
  FamilyService(this._ensurePatient, this._sync, this._remote);

  /// Creates this phone's patient profile if it has none yet.
  final Future<LocalPatient> Function() _ensurePatient;
  final SyncEngine _sync;
  final RemoteApi _remote;

  /// Syncs first, so the server knows this phone's circle.
  Future<String> _circle(DateTime now) async {
    final patient = await _ensurePatient();
    final result = await _sync.sync(now);
    if (!result.ok) throw OfflineException(result.error);
    return patient.circleId;
  }

  Future<T> _online<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on OfflineException {
      rethrow;
    } catch (e) {
      throw OfflineException(e);
    }
  }

  /// Current caregivers, oldest first.
  Future<List<FamilyMember>> caregivers(DateTime now) async {
    final circle = await _circle(now);
    final rows = await _online(() => _remote.members(circle));
    return [
      for (final r in rows)
        if (r['role'] == 'caregiver' && r['removed_at'] == null)
          FamilyMember(
            personId: r['id']! as String,
            name: r['display_name']! as String,
          ),
    ];
  }

  /// A code a family member enters on their phone to join.
  Future<String> inviteCaregiver(DateTime now) async {
    final circle = await _circle(now);
    return _online(() => _remote.createInvite(circle, 'caregiver'));
  }

  Future<void> remove(FamilyMember member) =>
      _online(() => _remote.removeCaregiver(member.personId));
}

/// Shows "ABCD EFGH" so a code is easy to read aloud.
String spacedCode(String code) =>
    code.length == 8 ? '${code.substring(0, 4)} ${code.substring(4)}' : code;
