import 'dart:async';

import 'package:domain/domain.dart' show LocalDate;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

import '../data/local/care_repository.dart';
import '../data/local/database.dart';
import '../data/local/dose_journal.dart';
import '../data/sync/remote_api.dart';
import '../data/sync/supabase_remote.dart';
import '../data/sync/sync_engine.dart';
import '../l10n/generated/app_localizations.dart';
import '../reminders/local_notifications.dart';
import '../reminders/reminder_service.dart';
import '../reminders/reminder_text.dart';
import '../scan/din_lookup.dart';
import '../scan/label_scanner.dart';
import '../scan/live_label_reader.dart';
import '../ui/locale.dart';
import 'caregiver.dart';
import 'family.dart';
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

/// DIN hint while reviewing a scanned label. Tests override this.
final dinLookupProvider = Provider<DinLookup>((ref) => HealthCanadaDinLookup());

/// Live label reading for the dose-time bottle check. Tests override this.
final liveLabelReaderProvider = Provider<LiveLabelReader>(
  (ref) => MlKitLiveLabelReader(),
);

/// Label reading. Tests override this with a fake.
final labelScannerProvider = Provider<LabelScanner>(
  (ref) => MlKitLabelScanner(),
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

/// As-needed medications for Today. Invalidated with [todayProvider].
final whenNeededProvider = FutureProvider<List<WhenNeededEntry>>(
  (ref) =>
      ref.watch(todayServiceProvider).whenNeeded(ref.watch(clockProvider)()),
);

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
  if (actionId == ReminderActions.check) {
    ref.read(bottleCheckRequestProvider.notifier).request(slotKeys);
    return;
  }
  final changed = await applyReminderAction(
    ref.read(todayServiceProvider),
    actionId,
    slotKeys,
    ref.read(clockProvider)(),
  );
  if (changed) await afterChange(ref, l10n);
}

/// Doses a reminder's "Show the bottle" asked to check (spec 10.2 tier 2).
/// Today runs the check; each request is new even for the same doses.
typedef BottleCheckRequest = ({List<String> slotKeys, int serial});

class BottleCheckRequests extends Notifier<BottleCheckRequest?> {
  var _serial = 0;

  @override
  BottleCheckRequest? build() => null;

  void request(List<String> slotKeys) =>
      state = (slotKeys: slotKeys, serial: ++_serial);
}

final bottleCheckRequestProvider =
    NotifierProvider<BottleCheckRequests, BottleCheckRequest?>(
      BottleCheckRequests.new,
    );

/// After a write: reload Today, reschedule reminders, then sync in the
/// background (the UI never waits on the network, spec 5.3).
Future<void> afterChange(WidgetRef ref, AppLocalizations l10n) async {
  ref.invalidate(todayProvider);
  ref.invalidate(whenNeededProvider);
  ref.invalidate(historyProvider);
  ref.invalidate(medicationsProvider);
  await ref.read(remindersRefresherProvider)(l10n);
  unawaited(syncNow(ref, l10n));
}

/// The backend. Tests override this with a fake.
final remoteApiProvider = Provider<RemoteApi>((ref) => SupabaseRemote());

final syncEngineProvider = Provider<SyncEngine>(
  (ref) => SyncEngine(
    ref.watch(databaseProvider),
    ref.watch(repositoryProvider),
    ref.watch(journalProvider),
    ref.watch(remoteApiProvider),
  ),
);

/// Syncs with this phone's reminder health. When events from another device
/// arrive, reloads Today and re-plans reminders.
Future<SyncResult> syncNow(WidgetRef ref, AppLocalizations l10n) async {
  final gateway = ref.read(notificationGatewayProvider);
  DeviceHealthReport? health;
  try {
    final h = await gateway.health();
    health = (
      notifications: h.notifications,
      exactAlarms: h.exactAlarms,
      batteryOptimized: !await gateway.batteryUnrestricted(),
    );
  } catch (_) {
    health = null;
  }
  final result = await ref
      .read(syncEngineProvider)
      .sync(ref.read(clockProvider)(), health: health);
  if (result.merged > 0 || result.itemsChanged) {
    ref.invalidate(todayProvider);
    ref.invalidate(whenNeededProvider);
    ref.invalidate(medicationsProvider);
    ref.invalidate(historyProvider);
    await ref.read(remindersRefresherProvider)(l10n);
  }
  return result;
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

final familyServiceProvider = Provider<FamilyService>(
  (ref) => FamilyService(
    () => ensureLocalPatient(ref),
    ref.watch(syncEngineProvider),
    ref.watch(remoteApiProvider),
  ),
);

/// This phone's patient profile, created on first use in the current
/// language and the device's time zone.
Future<LocalPatient> ensureLocalPatient(Ref ref) async {
  final locale = ref.read(localeProvider);
  return ref
      .read(repositoryProvider)
      .ensurePatient(
        displayName: lookupAppLocalizations(locale).meName,
        language: locale.languageCode,
        timeZone: await ref.read(deviceZoneProvider)(),
        now: ref.read(clockProvider)(),
      );
}

/// Lets widgets call [ensureLocalPatient].
final patientEnsurerProvider = Provider<Future<LocalPatient> Function()>(
  (ref) =>
      () => ensureLocalPatient(ref),
);

/// Current caregivers. Invalidate after inviting or removing.
final familyProvider = FutureProvider<List<FamilyMember>>(
  (ref) =>
      ref.watch(familyServiceProvider).caregivers(ref.read(clockProvider)()),
);

final caregiverServiceProvider = Provider<CaregiverService>(
  (ref) => CaregiverService(
    ref.watch(remoteApiProvider),
    () => ref.read(repositoryProvider).deviceId(),
  ),
);

/// People this phone's account helps, with today's doses. Invalidate to
/// refresh.
final helpedProvider = FutureProvider<List<HelpedPerson>>(
  (ref) =>
      ref.watch(caregiverServiceProvider).helped(ref.read(clockProvider)()),
);

/// Past days for someone this phone helps, by circle. Invalidate to refresh.
final helpedHistoryProvider =
    FutureProvider.family<List<(LocalDate, List<HelpedDose>)>, String>(
      (ref, circleId) => ref
          .watch(caregiverServiceProvider)
          .history(circleId, ref.read(clockProvider)()),
    );

/// This phone's medications in use. Invalidate after changes.
final medicationsProvider = FutureProvider(
  (ref) =>
      ref.watch(todayServiceProvider).medications(ref.read(clockProvider)()),
);

/// Who uses this phone, chosen on first launch (spec 7.3, 9).
enum PhoneRole { patient, helper }

/// Null until the person finishes the first-launch steps. A phone that
/// already has a patient (installed before these steps existed) counts as
/// the patient's.
class PhoneRoleController extends AsyncNotifier<PhoneRole?> {
  static const settingKey = 'phone_role';

  @override
  Future<PhoneRole?> build() async {
    final repo = ref.read(repositoryProvider);
    final stored = await repo.setting(settingKey);
    for (final role in PhoneRole.values) {
      if (role.name == stored) return role;
    }
    return await repo.patient() != null ? PhoneRole.patient : null;
  }

  Future<void> choose(PhoneRole role) async {
    await ref.read(repositoryProvider).putSetting(settingKey, role.name);
    state = AsyncData(role);
  }
}

final phoneRoleProvider =
    AsyncNotifierProvider<PhoneRoleController, PhoneRole?>(
      PhoneRoleController.new,
    );
