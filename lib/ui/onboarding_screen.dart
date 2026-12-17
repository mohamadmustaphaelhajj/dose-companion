import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../l10n/generated/app_localizations.dart';
import '../reminders/reminder_text.dart';
import 'join_screen.dart';
import 'locale.dart';

enum _Step { welcome, role, notifications, alarms, battery }

/// First launch, gentle and in the person's language (spec 7.3): pick a
/// language, say who uses the phone, then one permission at a time with a
/// plain reason. Every permission can be skipped; Today shows what is
/// still missing.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  var _step = _Step.welcome;
  var _busy = false;

  /// Moves past [from] to the next permission this phone still needs, or
  /// finishes when none is left.
  Future<void> _advance(_Step from) async {
    final gateway = ref.read(notificationGatewayProvider);
    final health = await gateway.health();
    for (final step in [_Step.notifications, _Step.alarms, _Step.battery]) {
      if (step.index <= from.index) continue;
      final needed = switch (step) {
        _Step.notifications => !health.notifications,
        _Step.alarms => !health.exactAlarms,
        _ => !await gateway.batteryUnrestricted(),
      };
      if (needed) {
        if (mounted) setState(() => _step = step);
        return;
      }
    }
    if (!mounted) return;
    await ref.read(phoneRoleProvider.notifier).choose(PhoneRole.patient);
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _choosePatient(AppLocalizations l10n) async {
    // Permission requests need the notification setup first.
    await ref.read(notificationGatewayProvider).init(reminderLabels(l10n));
    await _advance(_Step.role);
  }

  Future<void> _chooseHelper() async {
    final joined = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const JoinScreen()));
    if (joined != true) return;
    ref.invalidate(helpedProvider);
    await ref.read(phoneRoleProvider.notifier).choose(PhoneRole.helper);
  }

  Future<void> _allow(_Step step) async {
    final gateway = ref.read(notificationGatewayProvider);
    switch (step) {
      case _Step.notifications:
        await gateway.requestNotifications();
      case _Step.alarms:
        await gateway.requestExactAlarms();
      case _Step.battery:
        await gateway.requestBatteryUnrestricted();
      case _Step.welcome || _Step.role:
        break;
    }
    ref.invalidate(reminderHealthProvider);
    ref.invalidate(batteryUnrestrictedProvider);
    await _advance(step);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          key: Key('onboarding-${_step.name}'),
          padding: const EdgeInsets.all(24),
          children: switch (_step) {
            _Step.welcome => _welcome(context, l10n),
            _Step.role => _role(context, l10n),
            _Step.notifications => _permission(
              context,
              l10n,
              icon: Icons.notifications_active_outlined,
              title: l10n.onboardNotificationsTitle,
              body: l10n.onboardNotificationsBody,
            ),
            _Step.alarms => _permission(
              context,
              l10n,
              icon: Icons.alarm,
              title: l10n.onboardAlarmsTitle,
              body: l10n.onboardAlarmsBody,
            ),
            _Step.battery => _permission(
              context,
              l10n,
              icon: Icons.battery_charging_full,
              title: l10n.batteryTitle,
              body: l10n.batteryBody,
            ),
          },
        ),
      ),
    );
  }

  static final _bigButton = FilledButton.styleFrom(
    minimumSize: const Size.fromHeight(56),
  );

  List<Widget> _welcome(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    final current = ref.watch(localeProvider);
    return [
      const SizedBox(height: 24),
      Text(l10n.appTitle, style: theme.textTheme.headlineMedium),
      const SizedBox(height: 12),
      Text(l10n.onboardWelcome, style: theme.textTheme.titleMedium),
      const SizedBox(height: 24),
      Text(l10n.languageSheetTitle, style: theme.textTheme.titleMedium),
      const SizedBox(height: 8),
      for (final locale in supportedAppLocales)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: OutlinedButton(
            key: Key('onboardLocale-${locale.languageCode}'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              backgroundColor: locale == current
                  ? theme.colorScheme.primaryContainer
                  : null,
            ),
            onPressed: () => ref.read(localeProvider.notifier).select(locale),
            child: Row(
              children: [
                Icon(
                  locale == current
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                ),
                const SizedBox(width: 12),
                Text(
                  localeNames[locale.languageCode]!,
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
          ),
        ),
      const SizedBox(height: 24),
      Text(l10n.notMedicalAdvice, style: theme.textTheme.bodyMedium),
      const SizedBox(height: 24),
      FilledButton(
        key: const Key('onboardContinue'),
        style: _bigButton,
        onPressed: () => setState(() => _step = _Step.role),
        child: Text(l10n.onboardContinue),
      ),
    ];
  }

  List<Widget> _role(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    Widget choice({
      required Key key,
      required IconData icon,
      required String title,
      required String hint,
      required VoidCallback onTap,
    }) => Card(
      key: key,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: InkWell(
        onTap: _busy ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Icon(icon, size: 40),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(hint, style: theme.textTheme.bodyLarge),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return [
      const SizedBox(height: 24),
      Text(l10n.onboardRoleTitle, style: theme.textTheme.headlineSmall),
      const SizedBox(height: 16),
      choice(
        key: const Key('rolePatient'),
        icon: Icons.medication_outlined,
        title: l10n.onboardRolePatient,
        hint: l10n.onboardRolePatientHint,
        onTap: () => _run(() => _choosePatient(l10n)),
      ),
      choice(
        key: const Key('roleHelper'),
        icon: Icons.favorite_outline,
        title: l10n.onboardRoleHelper,
        hint: l10n.onboardRoleHelperHint,
        onTap: () => _run(_chooseHelper),
      ),
      const SizedBox(height: 16),
      TextButton(
        key: const Key('onboardBack'),
        onPressed: () => setState(() => _step = _Step.welcome),
        child: Text(l10n.onboardBack),
      ),
    ];
  }

  List<Widget> _permission(
    BuildContext context,
    AppLocalizations l10n, {
    required IconData icon,
    required String title,
    required String body,
  }) {
    final theme = Theme.of(context);
    final step = _step;
    return [
      const SizedBox(height: 24),
      Icon(icon, size: 64, color: theme.colorScheme.primary),
      const SizedBox(height: 16),
      Text(title, style: theme.textTheme.headlineSmall),
      const SizedBox(height: 12),
      Text(body, style: theme.textTheme.titleMedium),
      const SizedBox(height: 32),
      FilledButton(
        key: const Key('onboardAllow'),
        style: _bigButton,
        onPressed: _busy ? null : () => _run(() => _allow(step)),
        child: Text(l10n.onboardAllow),
      ),
      const SizedBox(height: 8),
      TextButton(
        key: const Key('onboardNotNow'),
        style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: _busy ? null : () => _run(() => _advance(step)),
        child: Text(l10n.onboardNotNow),
      ),
    ];
  }
}
