import 'package:domain/domain.dart';

import '../app/today.dart';

/// Text for a reminder, in the patient's language.
typedef ReminderText = ({String title, String body});

/// Whether this phone can deliver reminders (spec 7.3 device health).
typedef ReminderHealth = ({bool notifications, bool exactAlarms});

/// Where reminders go: the platform's local notifications, or a fake in tests.
abstract interface class NotificationGateway {
  Future<void> init();

  /// Asks for notification and exact-alarm permission; true when allowed.
  Future<bool> requestPermissions();

  /// Current permission state, checked without prompting.
  Future<ReminderHealth> health();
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
