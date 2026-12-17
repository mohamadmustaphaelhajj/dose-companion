import 'dart:io' show Platform;

import 'package:domain/domain.dart' show PlannedReminder, Zones;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'reminder_service.dart';

/// flutter_local_notifications implementation of [NotificationGateway].
///
/// Android: the first delivery uses an alarm-style channel with a full-screen
/// intent, so it shows over the lock screen like a call; follow-ups use a
/// normal high-importance channel. iOS: time-sensitive notifications
/// (AlarmKit ring comes later, decision 2).
class LocalNotificationsGateway implements NotificationGateway {
  LocalNotificationsGateway([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();
  final FlutterLocalNotificationsPlugin _plugin;

  static const ringChannel = AndroidNotificationChannel(
    'dose_ring',
    'Dose reminders',
    description: 'The first reminder for each dose. Rings like an alarm.',
    importance: Importance.max,
    audioAttributesUsage: AudioAttributesUsage.alarm,
  );
  static const followUpChannel = AndroidNotificationChannel(
    'dose_follow_up',
    'Dose follow-ups',
    description: 'Reminders for a dose that is not recorded yet.',
    importance: Importance.high,
  );

  @override
  Future<void> init() async {
    Zones.init();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    final android = _android;
    await android?.createNotificationChannel(ringChannel);
    await android?.createNotificationChannel(followUpChannel);
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => Platform.isAndroid
      ? _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
      : null;

  /// Asks for what reminders need, one permission at a time (spec 7.3).
  /// Returns whether notifications are allowed.
  @override
  Future<bool> requestPermissions() async {
    if (Platform.isIOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      return await ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    final android = _android;
    if (android == null) return false;
    final allowed = await android.requestNotificationsPermission() ?? false;
    if (await android.canScheduleExactNotifications() == false) {
      await android.requestExactAlarmsPermission();
    }
    return allowed;
  }

  @override
  Future<ReminderHealth> health() async {
    if (Platform.isIOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      final options = await ios?.checkPermissions();
      return (notifications: options?.isEnabled ?? false, exactAlarms: true);
    }
    final android = _android;
    if (android == null) return (notifications: false, exactAlarms: false);
    return (
      notifications: await android.areNotificationsEnabled() ?? false,
      exactAlarms: await android.canScheduleExactNotifications() ?? false,
    );
  }

  @override
  Future<void> cancelAll() => _plugin.cancelAll();

  @override
  Future<void> schedule(PlannedReminder r, ReminderText text) {
    final channel = r.ring ? ringChannel : followUpChannel;
    return _plugin.zonedSchedule(
      id: r.id,
      title: text.title,
      body: text.body,
      scheduledDate: tz.TZDateTime.from(r.at, tz.UTC),
      payload: r.slotKeys.join('\n'),
      androidScheduleMode: AndroidScheduleMode.alarmClock,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance: channel.importance,
          priority: r.ring ? Priority.max : Priority.high,
          category: r.ring
              ? AndroidNotificationCategory.alarm
              : AndroidNotificationCategory.reminder,
          fullScreenIntent: r.ring,
          audioAttributesUsage: r.ring
              ? AudioAttributesUsage.alarm
              : AudioAttributesUsage.notification,
          visibility: NotificationVisibility.public,
        ),
        iOS: const DarwinNotificationDetails(
          interruptionLevel: InterruptionLevel.timeSensitive,
          presentSound: true,
        ),
      ),
    );
  }
}
