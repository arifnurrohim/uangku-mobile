import 'package:flutter/material.dart';

const _primary = Color(0xFF00367A);
const _secondary = Color(0xFF5A6B86);
const _success = Color(0xFF177A4B);
const _warning = Color(0xFFA76100);

ThemeData buildAppTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: _primary,
    brightness: brightness,
    primary: isDark ? const Color(0xFFA9C7FF) : _primary,
    secondary: isDark ? const Color(0xFFB9C7E3) : _secondary,
    error: isDark ? const Color(0xFFFFB4AB) : const Color(0xFFBA1A1A),
    surface: isDark ? const Color(0xFF111821) : const Color(0xFFFBFDFF),
  );

  final background = isDark ? const Color(0xFF0B1118) : const Color(0xFFF4F7FC);
  final card = isDark ? const Color(0xFF151E29) : Colors.white;
  final outline = isDark ? const Color(0xFF3A4554) : const Color(0xFFD9E0EA);

  return _buildTheme(
    scheme: scheme,
    brightness: brightness,
    background: background,
    card: card,
    outline: outline,
  );
}

ThemeData buildCatppuccinTheme() {
  const base = Color(0xFF1E1E2E);
  const mantle = Color(0xFF181825);
  const surface1 = Color(0xFF45475A);
  const text = Color(0xFFCDD6F4);
  const lavender = Color(0xFFB4BEFE);
  const pink = Color(0xFFF5C2E7);
  const red = Color(0xFFF38BA8);

  final scheme = ColorScheme.fromSeed(
    seedColor: lavender,
    brightness: Brightness.dark,
  ).copyWith(
    primary: lavender,
    onPrimary: base,
    secondary: pink,
    onSecondary: base,
    error: red,
    onError: base,
    surface: base,
    onSurface: text,
  );

  return _buildTheme(
    scheme: scheme,
    brightness: Brightness.dark,
    background: base,
    card: mantle,
    outline: surface1,
  );
}

ThemeData _buildTheme({
  required ColorScheme scheme,
  required Brightness brightness,
  required Color background,
  required Color card,
  required Color outline,
}) {
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    canvasColor: background,
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      centerTitle: false,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      color: card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: outline.withValues(alpha: 0.7)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: card,
      indicatorColor: scheme.primary.withValues(alpha: 0.12),
      height: 72,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dividerTheme: DividerThemeData(color: outline.withValues(alpha: 0.7), space: 1),
  );
}

Color successColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? const Color(0xFF75D6A3) : _success;

Color warningColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? const Color(0xFFFFC06B) : _warning;
