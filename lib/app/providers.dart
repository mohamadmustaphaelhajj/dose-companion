import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

import '../data/local/care_repository.dart';
import '../data/local/database.dart';
import '../data/local/dose_journal.dart';
import '../l10n/generated/app_localizations.dart';
import '../reminders/local_notifications.dart';
import '../reminders/reminder_service.dart';
import '../reminders/reminder_text.dart';
import 'today.dart';

/// The on-device database. Tests override this with an in-memory one.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.open();
  ref.onDispose(db.close);
  return db;
});

final repositoryProvider = Provider<CareRepository>(
  (ref) => CareRepository(ref.watch(databaseProvider)),
);

final journalProvider = Provider<DoseJournal>(
  (ref) => DoseJournal(ref.watch(databaseProvider)),
);

final todayServiceProvider = Provider<TodayService>(
  (ref) =>
      TodayService(ref.watch(repositoryProvider), ref.watch(journalProvider)),
);

/// Current time. Tests override this to control the clock.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// The device's IANA time zone, used for a new patient's schedules.
final deviceZoneProvider = Provider<Future<String> Function()>(
  (ref) =>
      () async => (await FlutterTimezone.getLocalTimezone()).identifier,
);

/// Today's rows. Invalidate after any write.
final todayProvider = FutureProvider<List<TodayEntry>>((ref) {
  return ref.watch(todayServiceProvider).entries(ref.watch(clockProvider)());
});

/// Local notifications. Tests override this with a fake.
final notificationGatewayProvider = Provider<NotificationGateway>(
  (ref) => LocalNotificationsGateway(),
);

final reminderServiceProvider = Provider<ReminderService>(
  (ref) => ReminderService(
    ref.watch(todayServiceProvider),
    ref.watch(notificationGatewayProvider),
  ),
);

/// Re-plans every reminder after any change, in the current language.
Future<void> refreshReminders(Ref ref, AppLocalizations l10n) => ref
    .read(reminderServiceProvider)
    .refresh(ref.read(clockProvider)(), reminderText(l10n));

/// A reminder button tapped while the app is running: apply it, then reload
/// and re-plan.
Future<void> handleReminderAction(
  WidgetRef ref,
  AppLocalizations l10n,
  String actionId,
  List<String> slotKeys,
) async {
  final changed = await applyReminderAction(
    ref.read(todayServiceProvider),
    actionId,
    slotKeys,
    ref.read(clockProvider)(),
  );
  if (changed) await afterChange(ref, l10n);
}

/// After a write: reload Today and reschedule reminders.
Future<void> afterChange(WidgetRef ref, AppLocalizations l10n) async {
  ref.invalidate(todayProvider);
  ref.invalidate(historyProvider);
  await ref.read(remindersRefresherProvider)(l10n);
}

/// Lets widgets trigger [refreshReminders] without holding a [Ref].
final remindersRefresherProvider =
    Provider<Future<void> Function(AppLocalizations)>(
      (ref) =>
          (l10n) => refreshReminders(ref, l10n),
    );

/// Reminder permission state for the setup card. Invalidate after asking.
final reminderHealthProvider = FutureProvider<ReminderHealth>(
  (ref) => ref.watch(notificationGatewayProvider).health(),
);

/// Whether battery saving leaves reminders alone. Re-checked on resume.
final batteryUnrestrictedProvider = FutureProvider<bool>(
  (ref) => ref.watch(notificationGatewayProvider).batteryUnrestricted(),
);

/// The last 14 days, newest first.
final historyProvider = FutureProvider((ref) {
  return ref.watch(todayServiceProvider).history(ref.watch(clockProvider)());
});
