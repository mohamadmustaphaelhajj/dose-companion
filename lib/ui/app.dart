import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../l10n/generated/app_localizations.dart';
import 'helping_screen.dart';
import 'locale.dart';
import 'onboarding_screen.dart';
import 'today_screen.dart';
import 'theme.dart';

class DoseCompanionApp extends ConsumerWidget {
  const DoseCompanionApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: ref.watch(localeProvider),
      supportedLocales: supportedAppLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: const _Home(),
    );
  }
}

/// First launch shows the setup steps; afterwards the patient's Today or the
/// family member's list of people they help.
class _Home extends ConsumerWidget {
  const _Home();

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(phoneRoleProvider)) {
        AsyncData(value: PhoneRole.patient) => const TodayScreen(),
        AsyncData(value: PhoneRole.helper) => const HelpingScreen(),
        AsyncData(value: null) => const OnboardingScreen(),
        AsyncError() => const TodayScreen(),
        _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
      };
}
