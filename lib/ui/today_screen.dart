import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/benchmarks.dart';
import '../app/providers.dart';
import '../app/today.dart';
import '../l10n/generated/app_localizations.dart';
import '../reminders/reminder_text.dart';
import '../scan/label_scanner.dart';
import '../scan/live_label_reader.dart';
import 'add_item_screen.dart';
import 'family_screen.dart';
import 'history_screen.dart';
import 'live_bottle_screen.dart';
import 'medications_screen.dart';
import 'phone_check_screen.dart';
import 'language_sheet.dart';

/// Today's doses in time order (spec 6.5), with large Taken buttons.
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen>
    with WidgetsBindingObserver {
  bool _started = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// A reminder button may have recorded something while the app was in the
  /// background, so reload on return and re-plan (also catches a new day).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted) return;
    ref.invalidate(reminderHealthProvider);
    ref.invalidate(batteryUnrestrictedProvider);
    afterChange(ref, AppLocalizations.of(context));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _startReminders(AppLocalizations.of(context));
  }

  /// Sets up notifications and schedules reminders on every app start (iOS
  /// re-fill, spec 7.3). Permissions are asked during first-launch setup or
  /// from the setup card, never by surprise here.
  Future<void> _startReminders(AppLocalizations l10n) async {
    final gateway = ref.read(notificationGatewayProvider);
    await gateway.init(
      reminderLabels(l10n),
      onAction: (action, slotKeys) =>
          handleReminderAction(ref, l10n, action, slotKeys),
    );
    ref.invalidate(reminderHealthProvider);
    await ref.read(remindersRefresherProvider)(l10n);
    await syncNow(ref, l10n);
  }

  /// "Show the bottle" on a reminder: check the first of its doses that is
  /// still open and has something to match. Otherwise Today is simply shown.
  Future<void> _checkFromReminder(List<String> slotKeys) async {
    final service = ref.read(todayServiceProvider);
    final now = ref.read(clockProvider)();
    for (final key in slotKeys) {
      final entry = await service.entryFor(key, now);
      if (entry == null ||
          entry.state.status == DoseStatus.taken ||
          !canCheckBottle(entry.item)) {
        continue;
      }
      if (!mounted) return;
      await _DoseCard(entry: entry).checkBottle(context, ref);
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.listen(bottleCheckRequestProvider, (_, request) {
      if (request != null) _checkFromReminder(request.slotKeys);
    });
    final today = ref.watch(todayProvider);
    return Scaffold(
      appBar: AppBar(
        // Long-press: the phone check for testing (spec 17), out of the
        // way of everyday use.
        title: GestureDetector(
          key: const Key('todayTitle'),
          onLongPress: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const PhoneCheckScreen()),
          ),
          child: Text(l10n.todayTitle),
        ),
        actions: [
          IconButton(
            key: const Key('historyButton'),
            tooltip: l10n.historyTitle,
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const HistoryScreen()),
            ),
          ),
          IconButton(
            key: const Key('medicationsButton'),
            tooltip: l10n.helpedMedications,
            icon: const Icon(Icons.medication_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const MedicationsScreen(),
              ),
            ),
          ),
          IconButton(
            key: const Key('familyButton'),
            tooltip: l10n.familyTitle,
            icon: const Icon(Icons.group),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const FamilyScreen()),
            ),
          ),
          IconButton(
            key: const Key('languageButton'),
            tooltip: l10n.languageButton,
            icon: const Icon(Icons.language),
            onPressed: () => showLanguageSheet(context, ref),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('addMedication'),
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const AddItemScreen())),
        icon: const Icon(Icons.add),
        label: Text(l10n.addMedication),
      ),
      body: today.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (entries) => _TodayList(entries: entries),
      ),
    );
  }
}

class _TodayList extends ConsumerWidget {
  const _TodayList({required this.entries});
  final List<TodayEntry> entries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final whenNeeded = ref.watch(whenNeededProvider).value ?? const [];
    // Weekly or every-few-days medications can leave a day empty: say so
    // instead of "No medications yet".
    final hasMedications =
        (ref.watch(medicationsProvider).value ?? const []).isNotEmpty;
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 96),
      children: [
        const _ReminderSetupCard(),
        const _BatteryCard(),
        if (entries.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: hasMedications
                ? Text(
                    l10n.todayNothingToday,
                    key: const Key('todayNothing'),
                    style: theme.textTheme.titleMedium,
                  )
                : Text(
                    l10n.todayEmpty,
                    key: const Key('todayEmpty'),
                    style: theme.textTheme.titleMedium,
                  ),
          ),
        for (final entry in entries) _DoseCard(entry: entry),
        if (whenNeeded.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 4),
            child: Text(
              l10n.whenNeededTitle,
              style: theme.textTheme.titleLarge,
            ),
          ),
          for (final e in whenNeeded) _WhenNeededCard(entry: e),
        ],
        const SizedBox(height: 24),
        Text(l10n.notMedicalAdvice, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

/// "Taken 8:03 AM", plus "Bottle checked" when the label was matched first.
String takenText(BuildContext context, SlotState state) {
  final l10n = AppLocalizations.of(context);
  final taken = l10n.statusTakenAt(formatInstant(context, state.takenAt!));
  return state.bottleMatched ? '$taken · ${l10n.bottleChecked}' : taken;
}

String formatInstant(BuildContext context, DateTime instant) =>
    MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(instant.toLocal()));

String formatLocalTime(BuildContext context, LocalTime t) =>
    MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay(hour: t.hour, minute: t.minute));

class _DoseCard extends ConsumerWidget {
  const _DoseCard({required this.entry});
  final TodayEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = entry.state;
    final status = switch (state.status) {
      DoseStatus.pending => l10n.statusDue,
      DoseStatus.taken => takenText(context, state),
      DoseStatus.missed => l10n.statusMissed,
      DoseStatus.skipped => l10n.statusSkipped,
      DoseStatus.unsure => l10n.statusUnsure,
    };
    final taken = state.status == DoseStatus.taken;
    return Card(
      key: Key('dose-${entry.slot.key}'),
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              formatLocalTime(context, entry.slot.time),
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(entry.item.displayName, style: theme.textTheme.headlineSmall),
            if (entry.item.strengthText != null)
              Text(entry.item.strengthText!, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 8),
            Text(status, style: theme.textTheme.titleMedium),
            if (state.recordedOnTwoDevices)
              Text(
                l10n.twoDevices,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            const SizedBox(height: 12),
            if (taken)
              OutlinedButton(
                key: const Key('undoButton'),
                onPressed: () => _undo(context, ref),
                child: Text(l10n.undoButton),
              )
            else
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      key: const Key('takenButton'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                      ),
                      onPressed: () => _take(context, ref),
                      child: Text(l10n.takenButton),
                    ),
                  ),
                  if (state.status != DoseStatus.skipped) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('skipButton'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(56),
                        ),
                        onPressed: () => _skip(context, ref),
                        child: Text(l10n.skipButton),
                      ),
                    ),
                  ],
                ],
              ),
            if (!taken && canCheckBottle(entry.item))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: OutlinedButton.icon(
                  key: const Key('checkBottle'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  icon: const Icon(Icons.document_scanner_outlined),
                  label: Text(l10n.checkBottle),
                  onPressed: () => checkBottle(context, ref),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Reads the bottle's label and says whether it is the dose due (spec
  /// 10.3). Only "Right bottle" offers to record; anything else records
  /// nothing, and "I took it" on the card still works as before.
  Future<void> checkBottle(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final result = await _readBottle(context, ref);
    if (result == null || !context.mounted) return;
    final item = entry.item;
    final name = item.displayName;
    final strength = item.strengthText ?? '';
    switch (result) {
      case BottleMatched():
        final take = await _confirm(
          context,
          title: l10n.bottleRightTitle,
          body: l10n.bottleRightBody('$name $strength'.trim()),
          yes: l10n.takenButton,
          key: const Key('bottleRight'),
        );
        if (take && context.mounted) {
          await _take(context, ref, bottleMatched: true);
        }
      case BottleDifferentStrength(:final labelStrengths):
        await _info(
          context,
          l10n.bottleDifferentBody(labelStrengths.join(', '), name, strength),
          title: l10n.bottleDifferentTitle,
          key: const Key('bottleDifferent'),
        );
      case BottleOtherItem(item: final other):
        await _info(
          context,
          l10n.bottleOtherBody(
            '${other.displayName} ${other.strengthText ?? ''}'.trim(),
            name,
          ),
          title: l10n.bottleOtherTitle,
          key: const Key('bottleOther'),
        );
      case BottleNotConfirmed():
        final again = await _confirm(
          context,
          title: l10n.bottleUnsureTitle,
          body: l10n.bottleUnsureBody,
          yes: l10n.retry,
          key: const Key('bottleUnsure'),
        );
        if (again && context.mounted) await checkBottle(context, ref);
    }
  }

  /// The live camera first (spec 10.3 step 1). A single photo when the
  /// person asks for one or the live camera can't start; nothing when they
  /// go back, refused the camera, or log the dose themselves instead.
  Future<BottleResult?> _readBottle(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    // The side last used on this phone (spec 11: remember per device).
    final front =
        await ref.read(repositoryProvider).setting(bottleCameraSetting) ==
        'front';
    if (!context.mounted) return null;
    LiveCheckOutcome? outcome;
    try {
      final starting = Stopwatch()..start();
      final session = await ref
          .read(liveLabelReaderProvider)
          .open(front: front);
      Benchmarks.cameraStarts.add(starting.elapsed);
      if (!context.mounted) {
        await session.close();
        return null;
      }
      outcome = await Navigator.of(context).push<LiveCheckOutcome>(
        MaterialPageRoute(
          builder: (_) =>
              LiveBottleScreen(entry: entry, session: session, front: front),
        ),
      );
    } on CameraStartException catch (e) {
      if (e.problem == CameraProblem.denied) {
        if (context.mounted) {
          await _info(
            context,
            l10n.cameraDeniedBody,
            title: l10n.cameraDeniedTitle,
            key: const Key('cameraDenied'),
          );
        }
        return null;
      }
      outcome = const LiveUsePhoto();
    }
    if (!context.mounted) return null;
    switch (outcome) {
      case null:
        return null;
      case LiveFound(:final result):
        return result;
      case LiveLogMyself():
        await _take(context, ref);
        return null;
      case LiveUsePhoto():
        final String? text;
        try {
          text = await ref.read(labelScannerProvider).readLabel();
        } on LabelReadException catch (e) {
          if (context.mounted) showReadFailure(context, e);
          return null;
        }
        if (text == null) return null;
        return ref.read(todayServiceProvider).checkBottle(entry, text);
    }
  }

  Future<void> _take(
    BuildContext context,
    WidgetRef ref, {
    bool bottleMatched = false,
  }) async {
    final l10n = AppLocalizations.of(context);
    final service = ref.read(todayServiceProvider);
    final now = ref.read(clockProvider)();
    final check = await service.checkTake(entry, now);
    if (!context.mounted) return;
    var confirmed = false;
    switch (check) {
      case TakeOk():
        break;
      case TakeAlreadyRecorded(:final takenAt):
        await _info(
          context,
          l10n.alreadyRecorded(formatInstant(context, takenAt)),
        );
        return;
      case TakeRecent(:final lastTakenAt):
        confirmed = await _confirm(
          context,
          title: l10n.recentTitle,
          body: l10n.recentBody(formatInstant(context, lastTakenAt)),
          yes: l10n.recordAnyway,
        );
        if (!confirmed) return;
      case TakeEarly(:final scheduledAt):
        confirmed = await _confirm(
          context,
          title: l10n.earlyTitle,
          body: l10n.earlyBody(formatInstant(context, scheduledAt)),
          yes: l10n.recordNow,
        );
        if (!confirmed) return;
    }
    await service.recordTaken(
      entry,
      now,
      confirmed: confirmed,
      bottleMatched: bottleMatched,
    );
    await afterChange(ref, l10n);
  }

  Future<void> _skip(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    await ref
        .read(todayServiceProvider)
        .recordSkipped(entry, ref.read(clockProvider)());
    await afterChange(ref, l10n);
  }

  Future<void> _undo(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    await ref
        .read(todayServiceProvider)
        .undoTake(entry, ref.read(clockProvider)());
    await afterChange(ref, l10n);
  }

  static Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String body,
    required String yes,
    Key? key,
  }) async {
    final l10n = AppLocalizations.of(context);
    final result = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        key: key,
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            key: const Key('dialogCancel'),
            onPressed: () => Navigator.of(c).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('dialogConfirm'),
            onPressed: () => Navigator.of(c).pop(true),
            child: Text(yes),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  static Future<void> _info(
    BuildContext context,
    String body, {
    String? title,
    Key? key,
  }) {
    final l10n = AppLocalizations.of(context);
    return showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        key: key,
        title: title == null ? null : Text(title),
        content: Text(body),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(c).pop(),
            child: Text(l10n.ok),
          ),
        ],
      ),
    );
  }
}

/// Shown only when reminders cannot be delivered: one plain sentence per
/// missing permission and one button (spec 7.3, gentle onboarding).
class _ReminderSetupCard extends ConsumerWidget {
  const _ReminderSetupCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final health = ref.watch(reminderHealthProvider).value;
    if (health == null || (health.notifications && health.exactAlarms)) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      key: const Key('reminderSetupCard'),
      color: theme.colorScheme.errorContainer,
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.setupTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            if (!health.notifications)
              Text(l10n.setupNotifications, style: theme.textTheme.bodyLarge),
            if (!health.exactAlarms)
              Text(l10n.setupAlarms, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('setupButton'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              onPressed: () async {
                await ref
                    .read(notificationGatewayProvider)
                    .requestPermissions();
                ref.invalidate(reminderHealthProvider);
              },
              child: Text(l10n.setupButton),
            ),
          ],
        ),
      ),
    );
  }
}

/// Gentle battery guidance (spec 7.3), shown only once notifications and
/// alarms work: battery saving can delay reminders on many Android phones.
class _BatteryCard extends ConsumerWidget {
  const _BatteryCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final health = ref.watch(reminderHealthProvider).value;
    final unrestricted = ref.watch(batteryUnrestrictedProvider).value;
    if (health == null ||
        !health.notifications ||
        !health.exactAlarms ||
        unrestricted != false) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      key: const Key('batteryCard'),
      color: theme.colorScheme.secondaryContainer,
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.batteryTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(l10n.batteryBody, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 8),
            Text(l10n.batteryPhoneSettings, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('batteryButton'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              onPressed: () async {
                await ref
                    .read(notificationGatewayProvider)
                    .requestBatteryUnrestricted();
                ref.invalidate(batteryUnrestrictedProvider);
              },
              child: Text(l10n.batteryButton),
            ),
          ],
        ),
      ),
    );
  }
}

/// An as-needed medication: last time taken, prominently (spec 12), and
/// "I took one now". The label's limits only warn, never block, and the
/// app never suggests taking one.
class _WhenNeededCard extends ConsumerWidget {
  const _WhenNeededCard({required this.entry});
  final WhenNeededEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final last = entry.lastTakenAt;
    final id = entry.item.id;
    return Card(
      key: Key('whenNeeded-$id'),
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(entry.item.displayName, style: theme.textTheme.headlineSmall),
            if (entry.item.strengthText != null)
              Text(entry.item.strengthText!, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 8),
            Text(
              last == null
                  ? l10n.whenNeededNever
                  : l10n.whenNeededLast(_when(context, last)),
              key: Key('whenNeededLast-$id'),
              style: theme.textTheme.titleMedium,
            ),
            if (entry.takesToday.isNotEmpty)
              Text(
                l10n.whenNeededToday(entry.takesToday.length),
                style: theme.textTheme.bodyLarge,
              ),
            const SizedBox(height: 12),
            FilledButton(
              key: Key('whenNeededTake-$id'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              onPressed: () => _take(context, ref),
              child: Text(l10n.whenNeededTake),
            ),
            if (entry.takesToday.isNotEmpty) ...[
              const SizedBox(height: 8),
              OutlinedButton(
                key: Key('whenNeededUndo-$id'),
                onPressed: () => _undo(context, ref),
                child: Text(l10n.undoButton),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Today's time alone; an older take also shows its date.
  String _when(BuildContext context, DateTime t) {
    final time = formatInstant(context, t);
    if (entry.takesToday.isNotEmpty) return time;
    return '${MaterialLocalizations.of(context).formatShortDate(t.toLocal())} '
        '$time';
  }

  Future<void> _take(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final service = ref.read(todayServiceProvider);
    final now = ref.read(clockProvider)();
    final warning = switch (service.checkWhenNeeded(entry, now)) {
      WhenNeededOk() => null,
      WhenNeededTooSoon(:final lastTakenAt, :final hoursApart) =>
        l10n.whenNeededTooSoon(formatInstant(context, lastTakenAt), hoursApart),
      WhenNeededDailyMax(:final maxPerDay) => l10n.whenNeededMax(maxPerDay),
    };
    if (warning != null) {
      final ok = await _DoseCard._confirm(
        context,
        title: l10n.recentTitle,
        body: warning,
        yes: l10n.recordAnyway,
      );
      if (!ok) return;
    }
    await service.recordWhenNeeded(entry, now);
    await afterChange(ref, l10n);
  }

  Future<void> _undo(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    await ref
        .read(todayServiceProvider)
        .undoWhenNeeded(entry, ref.read(clockProvider)());
    await afterChange(ref, l10n);
  }
}

/// Says the phone couldn't read a photo, with the reason for testing.
void showReadFailure(BuildContext context, LabelReadException e) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      key: const Key('readFailure'),
      duration: const Duration(seconds: 10),
      content: Text(AppLocalizations.of(context).labelReadFailed(e.detail)),
    ),
  );
}
