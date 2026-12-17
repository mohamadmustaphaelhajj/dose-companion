import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/family.dart';
import '../app/providers.dart';
import '../l10n/generated/app_localizations.dart';

/// Who can see the patient's doses (spec 4.2): add a family member with a
/// code, or remove someone's access.
class FamilyScreen extends ConsumerWidget {
  const FamilyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final family = ref.watch(familyProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.familyTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.familyIntro, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('inviteButton'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
            ),
            icon: const Icon(Icons.person_add),
            label: Text(l10n.familyAdd),
            onPressed: () => _invite(context, ref),
          ),
          const SizedBox(height: 24),
          ...family.when(
            loading: () => [const Center(child: CircularProgressIndicator())],
            error: (e, _) => [
              _OfflineNote(onRetry: () => ref.invalidate(familyProvider)),
            ],
            data: (members) => members.isEmpty
                ? [
                    Text(
                      l10n.familyNone,
                      key: const Key('familyEmpty'),
                      style: theme.textTheme.titleMedium,
                    ),
                  ]
                : [
                    for (final m in members)
                      ListTile(
                        key: Key('member-${m.personId}'),
                        minTileHeight: 56,
                        leading: const Icon(Icons.person),
                        title: Text(m.name, style: theme.textTheme.titleMedium),
                        trailing: TextButton(
                          key: Key('remove-${m.personId}'),
                          onPressed: () => _remove(context, ref, m),
                          child: Text(l10n.familyRemove),
                        ),
                      ),
                  ],
          ),
        ],
      ),
    );
  }

  Future<void> _invite(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final code = await ref
          .read(familyServiceProvider)
          .inviteCaregiver(ref.read(clockProvider)());
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (c) => _CodeDialog(code: code),
      );
    } on OfflineException {
      messenger.showSnackBar(SnackBar(content: Text(l10n.familyOffline)));
    }
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    FamilyMember member,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l10n.familyRemoveTitle(member.name)),
        content: Text(l10n.familyRemoveBody),
        actions: [
          TextButton(
            key: const Key('dialogCancel'),
            onPressed: () => Navigator.of(c).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('dialogConfirm'),
            onPressed: () => Navigator.of(c).pop(true),
            child: Text(l10n.familyRemove),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(familyServiceProvider).remove(member);
    } on OfflineException {
      messenger.showSnackBar(SnackBar(content: Text(l10n.familyOffline)));
    }
    ref.invalidate(familyProvider);
  }
}

class _CodeDialog extends StatelessWidget {
  const _CodeDialog({required this.code});
  final String code;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(l10n.familyCodeTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Codes are Latin letters and digits: keep them left-to-right in
          // Arabic too.
          Directionality(
            textDirection: TextDirection.ltr,
            child: SelectableText(
              spacedCode(code),
              key: const Key('inviteCode'),
              textAlign: TextAlign.center,
              style: theme.textTheme.displaySmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
                letterSpacing: 2,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(l10n.familyCodeBody, style: theme.textTheme.bodyLarge),
        ],
      ),
      actions: [
        TextButton(
          key: const Key('copyCode'),
          onPressed: () => Clipboard.setData(ClipboardData(text: code)),
          child: Text(l10n.familyCopy),
        ),
        FilledButton(
          key: const Key('dialogConfirm'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.familyDone),
        ),
      ],
    );
  }
}

class _OfflineNote extends StatelessWidget {
  const _OfflineNote({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      key: const Key('familyOffline'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.familyOffline, style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('retryButton'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: onRetry,
          child: Text(l10n.retry),
        ),
      ],
    );
  }
}
