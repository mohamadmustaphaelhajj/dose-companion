import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../l10n/generated/app_localizations.dart';
import 'helped_person_screen.dart';
import 'join_screen.dart';
import 'language_sheet.dart';

/// Home for a family member's phone: the people they help, joining with
/// another code, and a way to use reminders here too.
class HelpingScreen extends ConsumerWidget {
  const HelpingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final helped = ref.watch(helpedProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.familyHelping),
        actions: [
          IconButton(
            key: const Key('languageButton'),
            tooltip: l10n.languageButton,
            icon: const Icon(Icons.language),
            onPressed: () => showLanguageSheet(context, ref),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(helpedProvider.future),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ...helped.when(
              loading: () => const [Center(child: CircularProgressIndicator())],
              error: (_, _) => [
                Text(l10n.familyOffline, style: theme.textTheme.bodyLarge),
                TextButton(
                  onPressed: () => ref.invalidate(helpedProvider),
                  child: Text(l10n.retry),
                ),
              ],
              data: (people) => [
                for (final p in people)
                  Card(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    child: ListTile(
                      key: Key('helped-${p.circleId}'),
                      minTileHeight: 72,
                      leading: const Icon(Icons.favorite_outline),
                      title: Text(p.name, style: theme.textTheme.titleLarge),
                      subtitle: Text(switch (p
                          .late(ref.read(clockProvider)())
                          .length) {
                        0 => l10n.helpedOnTrack,
                        final n => l10n.helpedLateCount(n),
                      }, key: Key('lateCount-${p.circleId}')),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              HelpedPersonScreen(circleId: p.circleId),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              key: const Key('joinButton'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              icon: const Icon(Icons.vpn_key_outlined),
              label: Text(l10n.familyJoin),
              onPressed: () async {
                final joined = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => const JoinScreen()),
                );
                if (joined == true) ref.invalidate(helpedProvider);
              },
            ),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('useRemindersHere'),
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () => ref
                  .read(phoneRoleProvider.notifier)
                  .choose(PhoneRole.patient),
              child: Text(l10n.helpingUseReminders),
            ),
          ],
        ),
      ),
    );
  }
}
