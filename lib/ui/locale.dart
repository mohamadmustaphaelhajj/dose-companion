import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// App languages (spec D3). Label scanning languages are separate (EN, TR).
const supportedAppLocales = [Locale('en'), Locale('fr'), Locale('ar')];

/// Each language's own name, so a person can find theirs in any UI language.
const localeNames = {'en': 'English', 'fr': 'Français', 'ar': 'العربية'};

/// First launch uses the device language if supported, otherwise English
/// (spec 16). Persistence per person arrives with local storage in Phase 1.
Locale initialLocale(List<Locale> deviceLocales) {
  for (final device in deviceLocales) {
    for (final supported in supportedAppLocales) {
      if (supported.languageCode == device.languageCode) return supported;
    }
  }
  return const Locale('en');
}

class LocaleController extends Notifier<Locale> {
  @override
  Locale build() => initialLocale(PlatformDispatcher.instance.locales);

  /// Applies immediately, without a restart.
  void select(Locale locale) {
    if (supportedAppLocales.contains(locale)) state = locale;
  }
}

final localeProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);
