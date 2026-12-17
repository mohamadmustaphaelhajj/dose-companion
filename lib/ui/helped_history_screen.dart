import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../l10n/generated/app_localizations.dart';
import 'today_screen.dart' show formatInstant, formatLocalTime;

/// The last week for someone this phone helps, newest first, read from the
/// server. Family members see "Missed" where the patient sees
/// "Not recorded" (spec 6.9).
class HelpedHistoryScreen extends ConsumerWidget {
  const HelpedHistoryScreen({
    super.key,
    required this.circleId,
    required this.name,
  });
  final String circleId;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final history = ref.watch(helpedHistoryProvider(circleId));
    return Scaffold(
      appBar: AppBar(title: Text('${l10n.historyTitle} · $name')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(helpedHistoryProvider(circleId).future),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ...history.when(
              loading: () => const [Center(child: CircularProgressIndicator())],
              error: (_, _) => [
                Text(
                  l10n.familyOffline,
                  key: const Key('historyOffline'),
                  style: theme.textTheme.bodyLarge,
                ),
                TextButton(
                  onPressed: () =>
                      ref.invalidate(helpedHistoryProvider(circleId)),
                  child: Text(l10n.retry),
                ),
              ],
              data: (days) => days.isEmpty
                  ? [
                      Text(
                        l10n.historyEmpty,
                        key: const Key('historyEmpty'),
                        style: theme.textTheme.titleMedium,
                      ),
                    ]
                  : [
                      for (final (date, doses) in days) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 16, bottom: 4),
                          child: Text(
                            DateFormat.yMMMMEEEEd(
                              locale,
                            ).format(DateTime(date.year, date.month, date.day)),
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        for (final d in doses)
                          ListTile(
                            key: Key('past-${d.slot.key}'),
                            minTileHeight: 56,
                            leading: Text(
                              formatLocalTime(context, d.slot.time),
                              style: theme.textTheme.titleMedium,
                            ),
                            title: Text(d.itemName),
                            subtitle: Text(switch (d.state.status) {
                              DoseStatus.taken => l10n.statusTakenAt(
                                formatInstant(context, d.state.takenAt!),
                              ),
                              DoseStatus.skipped => l10n.statusSkipped,
                              DoseStatus.unsure => l10n.statusUnsure,
                              DoseStatus.missed => l10n.statusMissed,
                              DoseStatus.pending => l10n.statusDue,
                            }),
                          ),
                      ],
                    ],
            ),
          ],
        ),
      ),
    );
  }
}
