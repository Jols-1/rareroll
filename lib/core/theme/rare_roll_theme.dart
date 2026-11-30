import 'package:flutter/material.dart';

abstract final class RareRollColors {
  static const ink = Color(0xFF10131E);
  static const panel = Color(0xFF202638);
  static const slate = Color(0xFF34425A);
  static const cream = Color(0xFFF4EAD5);
  static const muted = Color(0xFFAEB8CA);
  static const mint = Color(0xFF42D6BC);
  static const coral = Color(0xFFF2766B);
  static const gold = Color(0xFFF5C66B);
}

abstract final class RareRollTheme {
  static final dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: RareRollColors.ink,
    colorScheme: const ColorScheme.dark(
      primary: RareRollColors.mint,
      onPrimary: RareRollColors.ink,
      surface: RareRollColors.panel,
      onSurface: RareRollColors.cream,
      secondary: RareRollColors.gold,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: RareRollColors.ink,
      foregroundColor: RareRollColors.cream,
      centerTitle: false,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 56),
        shape: const RoundedRectangleBorder(),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w800,
          letterSpacing: 2,
        ),
      ),
    ),
  );

  static const heading = TextStyle(
    fontFamily: 'monospace',
    fontWeight: FontWeight.w900,
    letterSpacing: 3,
    color: RareRollColors.cream,
  );
}
