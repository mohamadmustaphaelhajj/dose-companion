import 'dart:ui' show DartPluginRegistrant, PlatformDispatcher;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../app/today.dart';
import '../data/local/care_repository.dart';
import '../data/local/database.dart';
import '../data/local/dose_journal.dart';
import '../l10n/generated/app_localizations.dart';
import '../ui/locale.dart';
import 'local_notifications.dart';
import 'reminder_service.dart';
import 'reminder_text.dart';

/// Runs when the person taps "Snooze" or "I'm not sure" on a reminder while
/// the app is closed. The platform starts a separate Dart isolate for it, so
/// this opens its own database connection (shared across isolates), records
/// the action, and re-plans reminders.
@pragma('vm:entry-point')
Future<void> onReminderActionInBackground(NotificationResponse response) async {
  final action = response.actionId;
  if (action == null || action.isEmpty) return;
  DartPluginRegistrant.ensureInitialized();
  final db = AppDatabase.open();
  try {
    final today = TodayService(CareRepository(db), DoseJournal(db));
    final now = DateTime.now();
    final changed = await applyReminderAction(
      today,
      action,
      ReminderActions.slotKeys(response.payload),
      now,
    );
    if (!changed) return;
    final repo = CareRepository(db);
    final l10n = lookupAppLocalizations(
      storedLocale(await repo.setting(localeSettingKey)) ??
          initialLocale(PlatformDispatcher.instance.locales),
    );
    final gateway = LocalNotificationsGateway();
    await gateway.init(reminderLabels(l10n));
    await ReminderService(today, gateway).refresh(now, reminderText(l10n));
  } catch (e) {
    // Never crash the background isolate; the next app start re-plans.
    debugPrint('Reminder action failed: $e');
  } finally {
    await db.close();
  }
}
