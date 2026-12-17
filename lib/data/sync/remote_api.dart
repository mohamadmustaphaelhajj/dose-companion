/// The hosted backend, as the sync engine sees it (spec 5.3). Rows use the
/// server's column names. Tests use a fake; the app uses Supabase.
abstract interface class RemoteApi {
  /// Signs this phone in silently (anonymous account) when needed, and
  /// returns the account id. Patients never see a sign-in screen (spec 4.1).
  Future<String> signIn();

  /// Registers this phone's offline-created circle and patient ids. Safe to
  /// repeat.
  Future<void> claimCircle({
    required String circleId,
    required String personId,
    required String displayName,
    required String language,
    required String timeZone,
  });

  /// The circle's `items` and `schedules` rows.
  Future<Map<String, List<Map<String, Object?>>>> itemsAndSchedules(
    String circleId,
  );

  /// Archives an item: no new doses from [at]; history stays.
  Future<void> archiveItem(String itemId, DateTime at);

  /// Turns an item's bottle check on or off: [method] is the stored
  /// `verification_method` ('none' for off), changed at [at].
  Future<void> setItemVerification(String itemId, String method, DateTime at);

  /// Creates or updates items (archive is an update).
  Future<void> upsertItems(List<Map<String, Object?>> rows);

  /// Adds schedule versions; ones already there are left alone.
  Future<void> insertSchedules(List<Map<String, Object?>> rows);

  /// Adds journal events; ones already there are left alone (idempotent).
  Future<void> insertEvents(List<Map<String, Object?>> rows);

  /// Events the server received after [since], oldest first, at most
  /// [limit]. Each row includes `received_at`.
  Future<List<Map<String, Object?>>> eventsSince(
    String circleId,
    DateTime? since, {
    int limit = 500,
  });

  /// Creates or updates this phone's device-health row (spec 7.3).
  Future<void> reportHealth(Map<String, Object?> row);

  /// A new single-use, 24-hour invite code for [role] ('caregiver' or
  /// 'patient'). Only its hash is kept on the server (spec 4.2).
  Future<String> createInvite(String circleId, String role);

  /// The circle's people, including removed ones (`removed_at` set).
  Future<List<Map<String, Object?>>> members(String circleId);

  /// Changes the signed-in person's own display name.
  Future<void> updateMyName(String personId, String displayName);

  /// Ends a caregiver's access at once (spec 4.2).
  Future<void> removeCaregiver(String personId);

  /// Joins a circle with a code. Returns `{"circle_id": ...}` or
  /// `{"error": "invalid_code" | "code_already_used" | "code_expired" |
  /// "too_many_attempts" | "already_a_member"}`.
  Future<Map<String, Object?>> redeemInvite({
    required String code,
    required String displayName,
    required String language,
    required String timeZone,
  });

  /// Circles where the signed-in account is an active caregiver.
  Future<List<String>> caregiverCircles(String userId);

  /// What a caregiver needs to show one patient: `persons`, `items`,
  /// `schedules`, `events` (recorded since [since]) and `health` rows.
  Future<Map<String, List<Map<String, Object?>>>> circleSnapshot(
    String circleId,
    DateTime since,
  );
}
