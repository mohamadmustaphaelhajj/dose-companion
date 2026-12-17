import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/caregiver.dart';
import '../app/providers.dart';
import '../l10n/generated/app_localizations.dart';
import '../ui/locale.dart';

/// A family member enters the code from the patient's phone (spec 4.2).
/// Pops `true` after joining.
class JoinScreen extends ConsumerStatefulWidget {
  const JoinScreen({super.key});

  @override
  ConsumerState<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends ConsumerState<JoinScreen> {
  final _code = TextEditingController();
  final _name = TextEditingController();
  String? _error;
  var _busy = false;

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final l10n = AppLocalizations.of(context);
    final code = CaregiverService.normalizeCode(_code.text);
    if (code.length != 8) return setState(() => _error = l10n.joinCodeRequired);
    if (_name.text.trim().isEmpty) {
      return setState(() => _error = l10n.joinNameRequired);
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(caregiverServiceProvider)
          .join(
            code: code,
            displayName: _name.text,
            language: ref.read(localeProvider).languageCode,
            timeZone: await ref.read(deviceZoneProvider)(),
          );
      if (mounted) Navigator.of(context).pop(true);
    } on JoinException catch (e) {
      setState(
        () => _error = switch (e.error) {
          JoinError.invalidCode => l10n.joinInvalid,
          JoinError.codeAlreadyUsed => l10n.joinUsed,
          JoinError.codeExpired => l10n.joinExpired,
          JoinError.tooManyAttempts => l10n.joinTooMany,
          JoinError.alreadyAMember => l10n.joinAlready,
          JoinError.offline => l10n.familyOffline,
        },
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.joinTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.joinIntro, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 16),
          Directionality(
            textDirection: TextDirection.ltr,
            child: TextField(
              key: const Key('codeField'),
              controller: _code,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              enableSuggestions: false,
              style: theme.textTheme.headlineSmall,
              decoration: InputDecoration(labelText: l10n.joinCode),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('joinNameField'),
            controller: _name,
            maxLength: 80,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: l10n.joinName),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              key: const Key('joinError'),
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('joinSubmit'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
            ),
            onPressed: _busy ? null : _join,
            child: Text(l10n.joinButton),
          ),
        ],
      ),
    );
  }
}
