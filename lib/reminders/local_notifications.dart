import 'dart:io' show Platform;

import 'package:flutter/services.dart' show MethodChannel;

import 'package:domain/domain.dart' show PlannedReminder, Zones;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'background.dart';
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

  /// iOS shows buttons through a category registered at start-up.
  static const _iosCategory = 'dose';

  @override
  Future<void> init(
    ReminderLabels labels, {
    ReminderActionHandler? onAction,
  }) async {
    Zones.init();
    await _plugin.initialize(
      settings: InitializationSettings(
        android: const AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
          notificationCategories: [
            DarwinNotificationCategory(
              _iosCategory,
              actions: [
                DarwinNotificationAction.plain(
                  ReminderActions.check,
                  labels.check,
                  options: {DarwinNotificationActionOption.foreground},
                ),
                DarwinNotificationAction.plain(
                  ReminderActions.snooze,
                  labels.snooze,
                ),
                DarwinNotificationAction.plain(
                  ReminderActions.unsure,
                  labels.unsure,
                ),
              ],
            ),
          ],
        ),
      ),
      onDidReceiveNotificationResponse: (response) async {
        final action = response.actionId;
        if (action == null || action.isEmpty || onAction == null) return;
        await onAction(action, ReminderActions.slotKeys(response.payload));
      },
      onDidReceiveBackgroundNotificationResponse: onReminderActionInBackground,
    );
    // "Show the bottle" may have started the app: hand it over once ready.
    final launch = await _plugin.getNotificationAppLaunchDetails();
    final response = launch?.notificationResponse;
    if (onAction != null &&
        (launch?.didNotificationLaunchApp ?? false) &&
        response?.actionId == ReminderActions.check) {
      await onAction(
        ReminderActions.check,
        ReminderActions.slotKeys(response!.payload),
      );
    }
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
    final allowed = await requestNotifications();
    if (!Platform.isIOS) await requestExactAlarms();
    return allowed;
  }

  @override
  Future<bool> requestNotifications() async {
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
    return await _android?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<bool> requestExactAlarms() async {
    final android = _android;
    if (android == null) return true;
    if (await android.canScheduleExactNotifications() == true) return true;
    return await android.requestExactAlarmsPermission() ?? false;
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

  static const _battery = MethodChannel('dose_companion/battery');

  @override
  Future<bool> batteryUnrestricted() async {
    if (!Platform.isAndroid) return true;
    return await _battery.invokeMethod<bool>('isUnrestricted') ?? true;
  }

  @override
  Future<void> requestBatteryUnrestricted() async {
    if (Platform.isAndroid) {
      await _battery.invokeMethod<void>('requestUnrestricted');
    }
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
      payload: ReminderActions.payload(r.slotKeys),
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
          actions: [
            AndroidNotificationAction(
              ReminderActions.check,
              text.check,
              showsUserInterface: true,
            ),
            AndroidNotificationAction(ReminderActions.snooze, text.snooze),
            AndroidNotificationAction(ReminderActions.unsure, text.unsure),
          ],
        ),
        iOS: const DarwinNotificationDetails(
          interruptionLevel: InterruptionLevel.timeSensitive,
          presentSound: true,
          categoryIdentifier: _iosCategory,
        ),
      ),
    );
  }
}
