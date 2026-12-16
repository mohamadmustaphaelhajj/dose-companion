import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import 'locale.dart';

/// Language picker, reachable in one tap from the Today screen (spec 16).
Future<void> showLanguageSheet(BuildContext context, WidgetRef ref) {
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
