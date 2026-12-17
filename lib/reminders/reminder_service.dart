import 'package:domain/domain.dart';

import '../app/today.dart';

/// Text for a reminder and its buttons, in the patient's language.
typedef ReminderText = ({
  String title,
  String body,
  String snooze,
  String unsure,
  String check,
});

/// Whether this phone can deliver reminders (spec 7.3 device health).
typedef ReminderHealth = ({bool notifications, bool exactAlarms});

/// Button labels on a reminder, in the patient's language.
typedef ReminderLabels = ({String snooze, String unsure, String check});

/// Called when the person taps a reminder button while the app is running.
typedef ReminderActionHandler = Future<void> Function(
  String actionId,
  List<String> slotKeys,
);

/// Reminder buttons (spec 7.2). There is deliberately no "Taken" button: a
/// take is recorded in the app, after any early or recent-dose question, and
/// no button suggests taking another dose.
abstract final class ReminderActions {
  static const snooze = 'snooze';
  static const unsure = 'unsure';

  /// Opens the app straight into the bottle check for the dose (spec 10.2
  /// tier 2). Records nothing by itself.
  static const check = 'check';

  /// Slot keys travel in the notification payload, one per line.
  static String payload(List<String> slotKeys) => slotKeys.join('\n');
  static List<String> slotKeys(String? payload) => [
    for (final key in (payload ?? '').split('\n'))
      if (key.isNotEmpty) key,
  ];
}

/// Where reminders go: the platform's local notifications, or a fake in tests.
abstract interface class NotificationGateway {
  /// Sets up channels and buttons. [onAction] receives button taps that
  /// reach the running app; other taps go to the background handler.
  Future<void> init(ReminderLabels labels, {ReminderActionHandler? onAction});

  /// Asks for notification and exact-alarm permission; true when allowed.
  Future<bool> requestPermissions();

  /// Asks only to show notifications; true when allowed.
  Future<bool> requestNotifications();

  /// Opens the exact-alarm permission page where one exists (Android 12+);
  /// true when alarms are allowed afterwards.
  Future<bool> requestExactAlarms();

  /// Current permission state, checked without prompting.
  Future<ReminderHealth> health();

  /// False when Android battery saving may delay reminders (spec 7.3).
  /// Always true on iOS.
  Future<bool> batteryUnrestricted();

  /// Asks Android to let the app run in the background.
  Future<void> requestBatteryUnrestricted();
  Future<void> cancelAll();
  Future<void> schedule(PlannedReminder reminder, ReminderText text);
}

/// Keeps the phone's scheduled reminders equal to the plan (spec 7). Every
/// change (app start, add, take, skip, undo) re-plans from scratch, so a taken
/// dose's pending reminders disappear at once.
class ReminderService {
  ReminderService(this._today, this._gateway);
  final TodayService _today;
  final NotificationGateway _gateway;

  /// Re-plans and reschedules. Returns the plan, so callers can show
  /// "scheduled through".
  Future<ReminderPlan> refresh(
    DateTime now,
    ReminderText Function(PlannedReminder) text, {
    int cap = 60,
  }) async {
    final slots = await _today.reminderSlots(now);
    final plan = planReminders(slots, now: now.toUtc(), cap: cap);
    await _gateway.cancelAll();
    for (final r in plan.reminders) {
      await _gateway.schedule(r, text(r));
    }
    return plan;
  }
}

/// Applies a reminder button to each dose in the notification. Returns true
/// when anything changed, so the caller re-plans reminders.
Future<bool> applyReminderAction(
  TodayService today,
  String actionId,
  List<String> slotKeys,
  DateTime now,
) async {
  var changed = false;
  for (final key in slotKeys) {
    final entry = await today.entryFor(key, now);
    if (entry == null) continue;
    switch (actionId) {
      case ReminderActions.unsure:
        changed = await today.recordUnsure(entry, now) || changed;
      case ReminderActions.snooze:
        changed = await today.snooze(entry, now) != null || changed;
    }
  }
  return changed;
}
