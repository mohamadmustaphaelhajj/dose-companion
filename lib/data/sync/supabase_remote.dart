import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config.dart';
import 'remote_api.dart';

/// [RemoteApi] on Supabase. Initialised lazily, so the app starts and works
/// fully offline; the session is kept on the phone by supabase_flutter.
class SupabaseRemote implements RemoteApi {
  static Future<SupabaseClient>? _ready;

  Future<SupabaseClient> _client() => _ready ??= Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,
  ).then((s) => s.client);

  @override
  Future<String> signIn() async {
    final auth = (await _client()).auth;
    final user = auth.currentUser ?? (await auth.signInAnonymously()).user;
    if (user == null) throw StateError('Anonymous sign-in returned no user.');
    return user.id;
  }

  @override
  Future<void> claimCircle({
    required String circleId,
    required String personId,
    required String displayName,
    required String language,
    required String timeZone,
  }) async {
    await (await _client()).rpc<void>(
      'claim_my_circle',
      params: {
        'circle': circleId,
        'person': personId,
        'display_name': displayName,
        'language': language,
        'time_zone': timeZone,
      },
    );
  }

  @override
  Future<void> upsertItems(List<Map<String, Object?>> rows) async =>
      (await _client()).from('items').upsert(rows, onConflict: 'id');

  @override
  Future<void> insertSchedules(List<Map<String, Object?>> rows) async =>
      (await _client())
          .from('schedules')
          .upsert(rows, onConflict: 'id', ignoreDuplicates: true);

  @override
  Future<void> insertEvents(List<Map<String, Object?>> rows) async =>
      (await _client())
          .from('dose_events')
          .upsert(rows, onConflict: 'id', ignoreDuplicates: true);

  @override
  Future<List<Map<String, Object?>>> eventsSince(
    String circleId,
    DateTime? since, {
    int limit = 500,
  }) async {
    var query = (await _client())
        .from('dose_events')
        .select()
        .eq('circle_id', circleId);
    if (since != null) {
      query = query.gt('received_at', since.toUtc().toIso8601String());
    }
    return query.order('received_at', ascending: true).limit(limit);
  }

  @override
  Future<String> createInvite(String circleId, String role) async =>
      (await _client()).rpc<String>(
        'create_invite',
        params: {'circle': circleId, 'target_role': role},
      );

  @override
  Future<List<Map<String, Object?>>> members(String circleId) async =>
      (await _client())
          .from('persons')
          .select('id, role, display_name, removed_at, created_at')
          .eq('circle_id', circleId)
          .order('created_at', ascending: true);

  @override
  Future<void> removeCaregiver(String personId) async {
    await (await _client()).rpc<void>(
      'remove_caregiver',
      params: {'person': personId},
    );
  }

  @override
  Future<void> reportHealth(Map<String, Object?> row) async => (await _client())
      .from('device_health')
      .upsert(row, onConflict: 'device_id');
}
