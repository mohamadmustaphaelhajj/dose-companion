import 'package:material_ui/material_ui.dart';

/// Design tokens from spec 14.2.
abstract final class Tokens {
  static const background = Color(0xFFFAF8F4);
  static const ink = Color(0xFF1D1D1B);
  static const muted = Color(0xFF5E5B55);
  static const line = Color(0xFFE5E0D6);
  static const card = Color(0xFFFFFFFF);
  static const accent = Color(0xFF1F6F66);
  static const accentOnDark = Color(0xFF2FA394);
  static const accentSoft = Color(0xFFE3F0EE);
  static const warning = Color(0xFFB4501F);
  static const warningText = Color(0xFF8A3A12);
  static const warningSoft = Color(0xFFFBEBE2);

  /// Patient primary actions are at least 56 px high (spec 14.2).
  static const patientActionHeight = 56.0;
  static const radius = 20.0;
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Tokens.accent,
    primary: Tokens.accent,
    surface: Tokens.background,
    onSurface: Tokens.ink,
    error: Tokens.warning,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: Tokens.background,
    textTheme: const TextTheme(
      headlineMedium: TextStyle(
        fontSize: 30,
        fontWeight: FontWeight.w600,
        color: Tokens.ink,
      ),
      bodyLarge: TextStyle(fontSize: 17, color: Tokens.ink),
      bodyMedium: TextStyle(fontSize: 15, color: Tokens.muted),
      labelLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(Tokens.patientActionHeight),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Tokens.radius),
        ),
      ),
    ),
  );
}
