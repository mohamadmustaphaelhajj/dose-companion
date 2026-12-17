import 'package:dose_companion/app/providers.dart';
import 'package:domain/domain.dart';
import 'package:dose_companion/data/local/database.dart';
import 'package:dose_companion/reminders/reminder_service.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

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

List<Override> testOverrides(
  AppDatabase db,
  TestClock clock, [
  FakeNotifications? notifications,
]) => [
  notificationGatewayProvider.overrideWithValue(
    notifications ?? FakeNotifications(),
  ),
  databaseProvider.overrideWithValue(db),
  clockProvider.overrideWithValue(clock.call),
  deviceZoneProvider.overrideWithValue(() async => testZone),
];
