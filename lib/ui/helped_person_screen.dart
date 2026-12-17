import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/caregiver.dart';
import '../app/family.dart' show OfflineException;
import '../app/providers.dart';
import '../l10n/generated/app_localizations.dart';
import 'add_item_screen.dart';
import 'helped_history_screen.dart';
import 'today_screen.dart' show formatInstant, formatLocalTime, takenText;

/// Today for someone this phone helps, read from the server. Says when their
/// phone last reported, so old data never looks current (spec 5.3).
class HelpedPersonScreen extends ConsumerWidget {
  const HelpedPersonScreen({super.key, required this.circleId});
  final String circleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final people = ref.watch(helpedProvider);
    final person = people.value
        ?.where((p) => p.circleId == circleId)
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(person?.name ?? ''),
        actions: [
          if (person != null)
            IconButton(
              key: const Key('helpedHistory'),
              tooltip: l10n.historyTitle,
              icon: const Icon(Icons.history),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => HelpedHistoryScreen(
                    circleId: circleId,
                    name: person.name,
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: person == null
          ? null
          : FloatingActionButton.extended(
              key: const Key('helpedAddMedication'),
              icon: const Icon(Icons.add),
              label: Text(l10n.addMedication),
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AddItemScreen(
                      onSave: (item) => ref
                          .read(caregiverServiceProvider)
                          .addItem(person, item, ref.read(clockProvider)()),
                    ),
                  ),
                );
                ref.invalidate(helpedProvider);
              },
            ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(helpedProvider.future),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (people.hasError)
              Text(l10n.familyOffline, style: theme.textTheme.bodyLarge)
            else if (person == null)
              const Center(child: CircularProgressIndicator())
            else ...[
              Text(
                person.lastHeardFrom == null
                    ? l10n.helpedNeverHeard
                    : l10n.helpedLastHeard(
                        _ago(context, person.lastHeardFrom!),
                      ),
                key: const Key('lastHeard'),
                style: theme.textTheme.bodyLarge,
              ),
              if (person.phone case final phone?) ...[
                const SizedBox(height: 8),
                Wrap(
                  key: const Key('phoneHealth'),
                  spacing: 16,
                  runSpacing: 4,
                  children: [
                    _Check(l10n.healthNotifications, phone.notifications),
                    _Check(l10n.healthAlarms, phone.exactAlarms),
                    _Check(l10n.healthBattery, phone.battery),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              _Summary(person: person, now: ref.read(clockProvider)()),
              if (person.doses.isEmpty)
                Text(l10n.helpedEmpty, style: theme.textTheme.titleMedium),
              for (final d in person.doses) _DoseRow(person: person, dose: d),
              if (person.whenNeeded.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(l10n.whenNeededTitle, style: theme.textTheme.titleLarge),
                for (final w in person.whenNeeded)
                  ListTile(
                    key: Key('helpedWhenNeeded-${w.name}'),
                    minTileHeight: 56,
                    title: Text(w.name, style: theme.textTheme.titleMedium),
                    subtitle: Text(
                      w.takes.isEmpty
                          ? l10n.whenNeededNotToday
                          : w.takes
                                .map((t) => formatInstant(context, t))
                                .join(', '),
                    ),
                  ),
              ],
              if (person.medications.isNotEmpty) ...[
                const Divider(height: 32),
                Text(l10n.helpedMedications, style: theme.textTheme.titleLarge),
                for (final m in person.medications) ...[
                  ListTile(
                    key: Key('med-${m.id}'),
                    minTileHeight: 56,
                    title: Text(m.name, style: theme.textTheme.titleMedium),
                    subtitle: m.strength == null ? null : Text(m.strength!),
                    trailing: TextButton(
                      key: Key('stop-${m.id}'),
                      onPressed: () => _stop(context, ref, person, m),
                      child: Text(l10n.helpedStop),
                    ),
                  ),
                  if (m.checkMethod != null)
                    SwitchListTile(
                      key: Key('helpedBottleCheck-${m.id}'),
                      title: Text(l10n.bottleCheckSwitch),
                      value: m.checkOn,
                      onChanged: (on) => _setBottleCheck(context, ref, m, on),
                    ),
                ],
                const SizedBox(height: 80),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _stop(
    BuildContext context,
    WidgetRef ref,
    HelpedPerson person,
    HelpedMedication m,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l10n.helpedStopTitle(m.name)),
        content: Text(l10n.helpedStopBody(person.name)),
        actions: [
          TextButton(
            key: const Key('dialogCancel'),
            onPressed: () => Navigator.of(c).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('dialogConfirm'),
            onPressed: () => Navigator.of(c).pop(true),
            child: Text(l10n.helpedStop),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref
          .read(caregiverServiceProvider)
          .stop(m.id, ref.read(clockProvider)());
    } on OfflineException {
      messenger.showSnackBar(SnackBar(content: Text(l10n.familyOffline)));
    }
    ref.invalidate(helpedProvider);
  }

  Future<void> _setBottleCheck(
    BuildContext context,
    WidgetRef ref,
    HelpedMedication m,
    bool on,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(caregiverServiceProvider)
          .setBottleCheck(m, on, ref.read(clockProvider)());
    } on OfflineException {
      messenger.showSnackBar(SnackBar(content: Text(l10n.familyOffline)));
    }
    ref.invalidate(helpedProvider);
  }

  String _ago(BuildContext context, DateTime t) {
    final now = DateTime.now();
    final sameDay =
        t.toLocal().year == now.year &&
        t.toLocal().month == now.month &&
        t.toLocal().day == now.day;
    final time = formatInstant(context, t);
    return sameDay
        ? time
        : '${MaterialLocalizations.of(context).formatShortDate(t.toLocal())} $time';
  }
}

class _DoseRow extends ConsumerWidget {
  const _DoseRow({required this.person, required this.dose});
  final HelpedPerson person;
  final HelpedDose dose;

  Future<void> _record(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l10n.helpedRecordTitle(dose.itemName)),
        content: Text(l10n.helpedRecordBody(person.name)),
        actions: [
          TextButton(
            key: const Key('dialogCancel'),
            onPressed: () => Navigator.of(c).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('dialogConfirm'),
            onPressed: () => Navigator.of(c).pop(true),
            child: Text(l10n.helpedRecord),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref
          .read(caregiverServiceProvider)
          .recordTaken(person, dose, ref.read(clockProvider)());
    } on AlreadyTakenException {
      messenger.showSnackBar(SnackBar(content: Text(l10n.helpedAlreadyTaken)));
    } on OfflineException {
      messenger.showSnackBar(SnackBar(content: Text(l10n.familyOffline)));
    }
    ref.invalidate(helpedProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = dose.state;
    return ListTile(
      key: Key('helped-dose-${dose.slot.key}'),
      minTileHeight: 56,
      leading: Text(
        formatLocalTime(context, dose.slot.time),
        style: theme.textTheme.titleMedium,
      ),
      title: Text(dose.itemName, style: theme.textTheme.titleMedium),
      subtitle: Text(switch (state.status) {
        DoseStatus.pending => l10n.statusDue,
        DoseStatus.taken => takenText(context, state),
        DoseStatus.missed => l10n.statusMissed,
        DoseStatus.skipped => l10n.statusSkipped,
        DoseStatus.unsure => l10n.statusUnsure,
      }),
      trailing:
          state.status == DoseStatus.taken || state.status == DoseStatus.skipped
          ? null
          : TextButton(
              key: Key('record-${dose.slot.key}'),
              onPressed: () => _record(context, ref),
              child: Text(l10n.helpedRecord),
            ),
    );
  }
}

/// One item of the phone checklist: a check, or a warning to fix.
class _Check extends StatelessWidget {
  const _Check(this.label, this.ok);
  final String label;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = ok ? theme.colorScheme.primary : theme.colorScheme.error;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          ok ? Icons.check_circle : Icons.warning_amber,
          color: color,
          semanticLabel: ok ? null : '!',
        ),
        const SizedBox(width: 4),
        Text(label, style: theme.textTheme.bodyLarge),
      ],
    );
  }
}

/// "2 of 3 taken so far today" and, when needed, a banner listing doses not
/// recorded 30 minutes after their time (spec 13). If the phone has been
/// quiet since then, says it may be offline rather than implying a miss.
class _Summary extends StatelessWidget {
  const _Summary({required this.person, required this.now});
  final HelpedPerson person;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final counts = person.takenOfDue(now);
    final late = person.late(now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (counts.due > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              l10n.helpedTakenOfDue(counts.taken, counts.due),
              key: const Key('takenOfDue'),
              style: theme.textTheme.titleLarge,
            ),
          ),
        if (late.isNotEmpty)
          Card(
            key: const Key('lateBanner'),
            color: theme.colorScheme.errorContainer,
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l10n.helpedLateTitle, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 4),
                  for (final d in late)
                    Text(
                      l10n.helpedLateDose(
                        d.itemName,
                        formatLocalTime(context, d.slot.time),
                      ),
                      style: theme.textTheme.bodyLarge,
                    ),
                  if (person.phoneQuietSince(late.first.slot.scheduledAt)) ...[
                    const SizedBox(height: 8),
                    Text(
                      l10n.helpedPhoneQuiet(person.name),
                      key: const Key('phoneQuiet'),
                      style: theme.textTheme.bodyLarge,
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
