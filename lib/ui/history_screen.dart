import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../l10n/generated/app_localizations.dart';
import 'today_screen.dart' show formatInstant, formatLocalTime;

/// The last 14 days of doses, newest first. Read-only; patient wording
/// says "Not recorded" rather than "Missed" (spec 6.9).
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final history = ref.watch(historyProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.historyTitle)),
      body: history.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (days) => days.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.historyEmpty,
                  key: const Key('historyEmpty'),
                  style: theme.textTheme.titleMedium,
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final (date, entries) in days) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 16, bottom: 4),
                      child: Text(
                        DateFormat.yMMMMEEEEd(locale)
                            .format(DateTime(date.year, date.month, date.day)),
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    for (final e in entries)
                      ListTile(
                        minTileHeight: 56,
                        leading: Text(
                          formatLocalTime(context, e.slot.time),
                          style: theme.textTheme.titleMedium,
                        ),
                        title: Text(e.item.displayName),
                        subtitle: Text(switch (e.state.status) {
                          DoseStatus.taken => l10n.statusTakenAt(
                            formatInstant(context, e.state.takenAt!),
                          ),
                          DoseStatus.skipped => l10n.statusSkipped,
                          DoseStatus.unsure => l10n.statusUnsure,
                          DoseStatus.missed => l10n.statusNotRecorded,
                          DoseStatus.pending => l10n.statusDue,
                        }),
                      ),
                  ],
                ],
              ),
      ),
    );
  }
}
