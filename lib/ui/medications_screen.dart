import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../app/today.dart' show bottleCheckPossible;
import '../l10n/generated/app_localizations.dart';
import 'add_item_screen.dart';
import 'today_screen.dart' show formatLocalTime;

/// This phone's medications: change times or stop one (spec 4.3, 6.6).
class MedicationsScreen extends ConsumerWidget {
  const MedicationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final meds = ref.watch(medicationsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.helpedMedications)),
      body: meds.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (list) => list.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.todayEmpty,
                  key: const Key('medsEmpty'),
                  style: theme.textTheme.titleMedium,
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final (item, schedule) in list)
                    Card(
                      key: Key('myMed-${item.id}'),
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              item.displayName,
                              style: theme.textTheme.headlineSmall,
                            ),
                            if (item.strengthText != null)
                              Text(
                                item.strengthText!,
                                style: theme.textTheme.bodyLarge,
                              ),
                            const SizedBox(height: 4),
                            if (schedule.times.isNotEmpty)
                              Text(
                                [
                                  for (final t in schedule.times)
                                    formatLocalTime(context, t),
                                ].join(' · '),
                                style: theme.textTheme.titleMedium,
                              ),
                            Text(
                              describeDays(context, schedule),
                              key: Key('days-${item.id}'),
                              style: theme.textTheme.bodyLarge,
                            ),
                            if (bottleCheckPossible(item))
                              SwitchListTile(
                                key: Key('bottleCheck-${item.id}'),
                                contentPadding: EdgeInsets.zero,
                                title: Text(l10n.bottleCheckSwitch),
                                value: item.verificationMethod != 'none',
                                onChanged: (on) async {
                                  await ref
                                      .read(repositoryProvider)
                                      .setBottleCheck(
                                        item.id,
                                        on,
                                        ref.read(clockProvider)(),
                                      );
                                  if (!context.mounted) return;
                                  await afterChange(
                                    ref,
                                    AppLocalizations.of(context),
                                  );
                                  ref.invalidate(medicationsProvider);
                                },
                              ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (schedule.pattern !=
                                    SchedulePattern.asNeeded)
                                  OutlinedButton.icon(
                                    key: Key('changeTimes-${item.id}'),
                                    icon: const Icon(Icons.schedule),
                                    label: Text(l10n.changeTimes),
                                    onPressed: () async {
                                      await Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => AddItemScreen(
                                            editing: (item, schedule),
                                          ),
                                        ),
                                      );
                                      ref.invalidate(medicationsProvider);
                                    },
                                  ),
                                TextButton(
                                  key: Key('stopMine-${item.id}'),
                                  onPressed: () async {
                                    final ok = await showDialog<bool>(
                                      context: context,
                                      builder: (c) => AlertDialog(
                                        title: Text(
                                          l10n.helpedStopTitle(
                                            item.displayName,
                                          ),
                                        ),
                                        content: Text(l10n.stopMineBody),
                                        actions: [
                                          TextButton(
                                            key: const Key('dialogCancel'),
                                            onPressed: () =>
                                                Navigator.of(c).pop(false),
                                            child: Text(l10n.cancel),
                                          ),
                                          FilledButton(
                                            key: const Key('dialogConfirm'),
                                            onPressed: () =>
                                                Navigator.of(c).pop(true),
                                            child: Text(l10n.helpedStop),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (ok != true || !context.mounted) return;
                                    await ref
                                        .read(todayServiceProvider)
                                        .stop(
                                          item.id,
                                          ref.read(clockProvider)(),
                                        );
                                    if (!context.mounted) return;
                                    await afterChange(
                                      ref,
                                      AppLocalizations.of(context),
                                    );
                                    ref.invalidate(medicationsProvider);
                                  },
                                  child: Text(l10n.helpedStop),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

/// "Every day", "Mon, Wed, Fri", "Every 3 days" or "Every 8 hours".
String describeDays(BuildContext context, Schedule schedule) {
  final l10n = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).toLanguageTag();
  return switch (schedule.pattern) {
    SchedulePattern.weekly => [
      for (final d in schedule.daysOfWeek.toList()..sort())
        weekdayName(locale, d),
    ].join(', '),
    SchedulePattern.everyNDays => l10n.repeatEveryN(schedule.everyNDays!),
    SchedulePattern.everyNHours => l10n.lockedEveryHours(
      schedule.intervalHours!,
    ),
    SchedulePattern.asNeeded => l10n.repeatAsNeeded,
    _ => l10n.repeatDaily,
  };
}
