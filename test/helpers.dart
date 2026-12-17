import 'dart:async';

import 'package:dose_companion/app/providers.dart';
import 'package:domain/domain.dart';
import 'package:dose_companion/data/local/database.dart';
import 'package:dose_companion/data/sync/remote_api.dart';
import 'package:dose_companion/reminders/reminder_service.dart';
import 'package:dose_companion/scan/din_lookup.dart';
import 'package:dose_companion/scan/label_scanner.dart';
import 'package:dose_companion/scan/live_label_reader.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const testZone = 'America/Toronto';

/// A controllable clock for tests.
class TestClock {
  TestClock(this.now);
  DateTime now;
  DateTime call() => now;
}

AppDatabase memoryDb() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(NativeDatabase.memory());
}

/// Records what would be scheduled, instead of touching the platform.
class FakeNotifications implements NotificationGateway {
  final scheduled = <(PlannedReminder, ReminderText)>[];
  var permissionAsked = 0;
  ReminderHealth current = (notifications: true, exactAlarms: true);

  /// What permission the person grants when asked.
  ReminderHealth grantOnAsk = (notifications: true, exactAlarms: true);

  @override
  Future<ReminderHealth> health() async => current;
  var initialized = false;
  ReminderLabels? labels;
  ReminderActionHandler? onAction;

  @override
  Future<void> init(
    ReminderLabels labels, {
    ReminderActionHandler? onAction,
  }) async {
    initialized = true;
    this.labels = labels;
    this.onAction = onAction;
  }

  @override
  Future<bool> requestPermissions() async {
    permissionAsked++;
    current = grantOnAsk;
    return current.notifications;
  }

  var notificationsAsked = 0;
  var alarmsAsked = 0;

  @override
  Future<bool> requestNotifications() async {
    notificationsAsked++;
    current = (
      notifications: grantOnAsk.notifications,
      exactAlarms: current.exactAlarms,
    );
    return current.notifications;
  }

  @override
  Future<bool> requestExactAlarms() async {
    alarmsAsked++;
    current = (
      notifications: current.notifications,
      exactAlarms: grantOnAsk.exactAlarms,
    );
    return current.exactAlarms;
  }

  /// Battery saving state; asking grants it.
  var battery = true;
  var batteryAsked = 0;

  @override
  Future<bool> batteryUnrestricted() async => battery;

  @override
  Future<void> requestBatteryUnrestricted() async {
    batteryAsked++;
    battery = true;
  }

  @override
  Future<void> cancelAll() async => scheduled.clear();

  @override
  Future<void> schedule(PlannedReminder r, ReminderText text) async =>
      scheduled.add((r, text));
}

/// A phone whose first-launch setup is already done, as the patient's.
class SetUpPatientPhone extends PhoneRoleController {
  @override
  Future<PhoneRole?> build() async => PhoneRole.patient;
}

/// Overrides for widget tests. With [onboarded] false the app starts at the
/// first-launch steps; otherwise as a set-up patient phone.
List<Override> testOverrides(
  AppDatabase db,
  TestClock clock, [
  FakeNotifications? notifications,
  FakeRemote? remote,
  bool onboarded = true,
  FakeLabelScanner? scanner,
  FakeDinLookup? din,
  FakeLiveLabelReader? live,
]) => [
  liveLabelReaderProvider.overrideWithValue(
    live ?? FakeLiveLabelReader(CameraProblem.unavailable),
  ),
  dinLookupProvider.overrideWithValue(din ?? FakeDinLookup()),
  if (onboarded) phoneRoleProvider.overrideWith(SetUpPatientPhone.new),
  labelScannerProvider.overrideWithValue(scanner ?? FakeLabelScanner()),
  notificationGatewayProvider.overrideWithValue(
    notifications ?? FakeNotifications(),
  ),
  remoteApiProvider.overrideWithValue(remote ?? FakeRemote()),
  databaseProvider.overrideWithValue(db),
  clockProvider.overrideWithValue(clock.call),
  deviceZoneProvider.overrideWithValue(() async => testZone),
];

/// An in-memory backend that behaves like the Supabase tables: one row per
/// id, `on conflict do nothing` for schedules and events, and a server
/// `received_at` stamp for pulls.
class FakeRemote implements RemoteApi {
  String? userId;
  var signIns = 0;
  final claims = <String>[];
  final items = <String, Map<String, Object?>>{};
  final schedules = <String, Map<String, Object?>>{};
  final events = <String, Map<String, Object?>>{};
  final health = <String, Map<String, Object?>>{};

  /// When set, every call fails as if the phone were offline.
  Object? offline;
  var _received = DateTime.utc(2026, 12, 16);

  void _check() {
    if (offline != null) throw offline!;
  }

  /// Adds an event as if another device uploaded it.
  void addFromElsewhere(Map<String, Object?> row) => _store(row);

  void _store(Map<String, Object?> row) {
    if (events.containsKey(row['id'])) return;
    _received = _received.add(const Duration(seconds: 1));
    events[row['id']! as String] = {
      ...row,
      'received_at': _received.toIso8601String(),
    };
  }

  @override
  Future<String> signIn() async {
    _check();
    signIns++;
    return userId ??= 'user-1';
  }

  @override
  Future<void> claimCircle({
    required String circleId,
    required String personId,
    required String displayName,
    required String language,
    required String timeZone,
  }) async {
    _check();
    claims.add('$circleId/$personId');
  }

  @override
  Future<Map<String, List<Map<String, Object?>>>> itemsAndSchedules(
    String circleId,
  ) async {
    _check();
    return {
      'items': [
        for (final i in items.values)
          if (i['circle_id'] == circleId) i,
      ],
      'schedules': [
        for (final s in schedules.values)
          if (s['circle_id'] == circleId) s,
      ],
    };
  }

  @override
  Future<void> archiveItem(String itemId, DateTime at) async {
    _check();
    for (final snap in snapshots.values) {
      for (final i in snap['items']!) {
        if (i['id'] == itemId) i['archived_at'] = at.toIso8601String();
      }
    }
    items[itemId] = {...?items[itemId], 'archived_at': at.toIso8601String()};
  }

  @override
  Future<void> setItemVerification(
    String itemId,
    String method,
    DateTime at,
  ) async {
    _check();
    final change = {
      'verification_method': method,
      'verification_updated_at': at.toUtc().toIso8601String(),
    };
    for (final snap in snapshots.values) {
      for (final i in snap['items']!) {
        if (i['id'] == itemId) i.addAll(change);
      }
    }
    items[itemId] = {...?items[itemId], ...change};
  }

  @override
  Future<void> upsertItems(List<Map<String, Object?>> rows) async {
    _check();
    for (final r in rows) {
      items[r['id']! as String] = r;
    }
  }

  @override
  Future<void> insertSchedules(List<Map<String, Object?>> rows) async {
    _check();
    for (final r in rows) {
      schedules.putIfAbsent(r['id']! as String, () => r);
    }
  }

  @override
  Future<void> insertEvents(List<Map<String, Object?>> rows) async {
    _check();
    rows.forEach(_store);
  }

  @override
  Future<List<Map<String, Object?>>> eventsSince(
    String circleId,
    DateTime? since, {
    int limit = 500,
  }) async {
    _check();
    final rows =
        events.values
            .where((e) => e['circle_id'] == circleId)
            .where(
              (e) =>
                  since == null ||
                  DateTime.parse(e['received_at']! as String).isAfter(since),
            )
            .toList()
          ..sort(
            (a, b) => (a['received_at']! as String).compareTo(
              b['received_at']! as String,
            ),
          );
    return rows.take(limit).toList();
  }

  @override
  Future<void> reportHealth(Map<String, Object?> row) async {
    _check();
    health[row['device_id']! as String] = row;
  }

  /// People in the circle, as the server would return them.
  final people = <Map<String, Object?>>[];
  final invites = <(String, String)>[];
  var _codes = 0;

  @override
  Future<String> createInvite(String circleId, String role) async {
    _check();
    invites.add((circleId, role));
    return 'ABCD234${_codes++}';
  }

  @override
  Future<List<Map<String, Object?>>> members(String circleId) async {
    _check();
    return [...people];
  }

  final names = <String, String>{};

  @override
  Future<void> updateMyName(String personId, String displayName) async {
    _check();
    names[personId] = displayName;
  }

  /// Codes that join, and the error each other code returns.
  final joinable = <String, String>{};
  final joined = <(String, String)>[];
  final helpedCircles = <String>[];
  final snapshots = <String, Map<String, List<Map<String, Object?>>>>{};

  @override
  Future<Map<String, Object?>> redeemInvite({
    required String code,
    required String displayName,
    required String language,
    required String timeZone,
  }) async {
    _check();
    final circle = joinable[code];
    if (circle == null) return {'error': 'invalid_code'};
    if (circle.startsWith('error:')) return {'error': circle.substring(6)};
    joined.add((code, displayName));
    helpedCircles.add(circle);
    return {'circle_id': circle};
  }

  @override
  Future<List<String>> caregiverCircles(String userId) async {
    _check();
    return [...helpedCircles];
  }

  @override
  Future<Map<String, List<Map<String, Object?>>>> circleSnapshot(
    String circleId,
    DateTime since,
  ) async {
    _check();
    return snapshots[circleId]!;
  }

  @override
  Future<void> removeCaregiver(String personId) async {
    _check();
    final i = people.indexWhere((p) => p['id'] == personId);
    people[i] = {...people[i], 'removed_at': '2026-12-17T00:00:00Z'};
  }
}

/// The scrolling list of the screen on top (text fields have their own
/// inner scrollables, so `find.byType(Scrollable)` alone is ambiguous).
Finder formScrollable() => find
    .descendant(
      of: find.byType(ListView).last,
      matching: find.byType(Scrollable),
    )
    .first;

/// How the app shows an instant in English on this machine's time zone.
String shownTime(DateTime utc) => const DefaultMaterialLocalizations()
    .formatTimeOfDay(TimeOfDay.fromDateTime(utc.toLocal()));

/// Returns [text] as if the camera read it; null means the person cancelled.
class FakeLabelScanner implements LabelScanner {
  FakeLabelScanner([this.text]);
  String? text;
  var reads = 0;

  /// When set, reading fails with this reason.
  String? failure;

  /// Photos "Mark it on a photo" takes, in order; null when they run out
  /// (the person cancelled the camera).
  final photos = <LabelPhoto>[];
  var photosTaken = 0;
  var photosDeleted = 0;

  /// What each highlighted area reads as, in order; '' when they run out.
  final areaTexts = <String>[];
  final areasRead = <Rect>[];

  @override
  Future<LabelPhoto?> takePhoto() async {
    if (failure case final f?) throw LabelReadException(f);
    if (photosTaken >= photos.length) return null;
    final p = photos[photosTaken++];
    return LabelPhoto(
      path: p.path,
      size: p.size,
      onDispose: () async => photosDeleted++,
    );
  }

  @override
  Future<String> readArea(LabelPhoto photo, Rect area) async {
    areasRead.add(area);
    return areaTexts.isEmpty ? '' : areaTexts.removeAt(0);
  }

  @override
  Future<String?> readLabel() async {
    reads++;
    if (failure case final f?) throw LabelReadException(f);
    return text;
  }
}

/// A live camera whose frames the test feeds as text. By default (in
/// [testOverrides]) it can't start, so checks fall back to the photo.
class FakeLiveLabelReader implements LiveLabelReader {
  FakeLiveLabelReader([this.problem]);

  /// Why opening fails; null opens a session.
  CameraProblem? problem;
  final sessions = <FakeLiveSession>[];

  /// The `front` flag of each open, in order.
  final opened = <bool>[];

  FakeLiveSession get current => sessions.last;

  @override
  Future<LiveLabelSession> open({required bool front}) async {
    opened.add(front);
    if (problem case final p?) throw CameraStartException(p);
    final session = FakeLiveSession();
    sessions.add(session);
    return session;
  }
}

class FakeLiveSession implements LiveLabelSession {
  final _texts = StreamController<String>.broadcast();
  var closed = false;

  @override
  final stats = LiveStats();

  /// One frame's text.
  void frame(String text) {
    if (!closed) _texts.add(text);
  }

  @override
  Stream<String> get texts => _texts.stream;

  @override
  bool get canSwitch => true;

  @override
  Widget preview() =>
      const ColoredBox(key: Key('livePreview'), color: Color(0xFF202020));

  @override
  Future<void> close() async {
    if (closed) return;
    closed = true;
    await _texts.close();
  }
}

/// DIN lookups answered from a map; unknown DINs give no hint.
class FakeDinLookup implements DinLookup {
  FakeDinLookup([this.products = const {}]);
  final Map<String, DinProduct> products;
  final asked = <String>[];

  @override
  Future<DinProduct?> lookup(String din) async {
    asked.add(din);
    return products[din];
  }
}
