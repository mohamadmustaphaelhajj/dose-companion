import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/caregiver.dart';
import '../app/providers.dart';
import '../l10n/generated/app_localizations.dart';
import 'today_screen.dart' show formatInstant, formatLocalTime;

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
      appBar: AppBar(title: Text(person?.name ?? '')),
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
              if (person.doses.isEmpty)
                Text(l10n.helpedEmpty, style: theme.textTheme.titleMedium),
              for (final d in person.doses) _DoseRow(dose: d),
            ],
          ],
        ),
      ),
    );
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

class _DoseRow extends StatelessWidget {
  const _DoseRow({required this.dose});
  final HelpedDose dose;

  @override
  Widget build(BuildContext context) {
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
        DoseStatus.taken => l10n.statusTakenAt(
          formatInstant(context, state.takenAt!),
        ),
        DoseStatus.missed => l10n.statusMissed,
        DoseStatus.skipped => l10n.statusSkipped,
        DoseStatus.unsure => l10n.statusUnsure,
      }),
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
