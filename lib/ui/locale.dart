import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart' show repositoryProvider;

/// App languages (spec D3). Label scanning languages are separate (EN, TR).
const supportedAppLocales = [Locale('en'), Locale('fr'), Locale('ar')];

/// Each language's own name, so a person can find theirs in any UI language.
const localeNames = {'en': 'English', 'fr': 'Français', 'ar': 'العربية'};

/// First launch uses the device language if supported, otherwise English
/// (spec 16). A chosen language is kept on the phone.
Locale initialLocale(List<Locale> deviceLocales) {
  for (final device in deviceLocales) {
    for (final supported in supportedAppLocales) {
      if (supported.languageCode == device.languageCode) return supported;
    }
  }
  return const Locale('en');
}

/// Stored language code, if the person chose one.
const localeSettingKey = 'locale';

/// A stored language code as a supported locale, or null.
Locale? storedLocale(String? code) {
  for (final l in supportedAppLocales) {
    if (l.languageCode == code) return l;
  }
  return null;
}

class LocaleController extends Notifier<Locale> {
  var _chosen = false;

  @override
  Locale build() {
    _restore();
    return initialLocale(PlatformDispatcher.instance.locales);
  }

  Future<void> _restore() async {
    final stored = storedLocale(
      await ref.read(repositoryProvider).setting(localeSettingKey),
    );
    if (stored != null && !_chosen) state = stored;
  }

  /// Applies immediately, without a restart, and is remembered.
  Future<void> select(Locale locale) async {
    if (!supportedAppLocales.contains(locale)) return;
    _chosen = true;
    state = locale;
    await ref
        .read(repositoryProvider)
        .putSetting(localeSettingKey, locale.languageCode);
  }
}

final localeProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);
