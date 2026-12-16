import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import 'locale.dart';

/// Phase 0 stand-in for the Today screen: proves EN/FR/AR, RTL and the
/// language switcher (reachable in one tap, spec 16).
class PlaceholderScreen extends ConsumerWidget {
  const PlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.placeholderHeading,
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              Text(l10n.placeholderBody, style: theme.textTheme.bodyLarge),
              const Spacer(),
              Text(l10n.notMedicalAdvice, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('languageButton'),
                onPressed: () => _chooseLanguage(context, ref),
                icon: const Icon(Icons.language),
                label: Text(l10n.languageButton),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _chooseLanguage(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(l10n.languageSheetTitle)),
            for (final locale in supportedAppLocales)
              ListTile(
                key: Key('locale-${locale.languageCode}'),
                minTileHeight: 56,
                title: Text(localeNames[locale.languageCode]!),
                selected: ref.read(localeProvider) == locale,
                onTap: () {
                  ref.read(localeProvider.notifier).select(locale);
                  Navigator.of(sheetContext).pop();
                },
              ),
          ],
        ),
      ),
    );
  }
}
