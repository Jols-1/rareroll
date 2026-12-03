import 'package:flutter/material.dart';

import 'game_tokens.dart';

abstract final class RareRollColors {
  static const ink = Color(0xFF101820);
  static const panel = Color(0xFF1B2834);
  static const slate = Color(0xFF344B5D);
  static const cream = Color(0xFFF4EAD5);
  static const muted = Color(0xFFADBFCB);
  static const mint = Color(0xFF6BE3BA);
  static const coral = Color(0xFFFFA081);
  static const gold = Color(0xFFF5C66B);
  static const playmat = Color(0xFF153C40);
  static const brass = Color(0xFFBC9453);
  static const edge = Color(0xFF080F16);
}

abstract final class RareRollTheme {
  static final dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: RareRollColors.ink,
    dividerColor: RareRollColors.slate,
    textTheme: const TextTheme(
      bodyMedium: TextStyle(fontSize: 14, height: 1.45),
      bodyLarge: TextStyle(fontSize: 16, height: 1.45),
      titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
      titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
    colorScheme: const ColorScheme.dark(
      primary: GameTokens.teal,
      onPrimary: RareRollColors.ink,
      surface: GameTokens.hud,
      onSurface: RareRollColors.cream,
      secondary: GameTokens.gold,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: RareRollColors.ink,
      foregroundColor: RareRollColors.cream,
      centerTitle: false,
      scrolledUnderElevation: 0,
      toolbarHeight: 60,
    ),
    tooltipTheme: const TooltipThemeData(
      waitDuration: Duration(milliseconds: 700),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      indicatorShape: BeveledRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(4)),
      ),
    ),
    navigationRailTheme: const NavigationRailThemeData(
      indicatorShape: BeveledRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(4)),
      ),
    ),
    dialogTheme: const DialogThemeData(
      shape: BeveledRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(6)),
      ),
    ),
    cardTheme: CardThemeData(
      color: RareRollColors.panel,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
        side: const BorderSide(color: RareRollColors.slate),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        side: const BorderSide(color: RareRollColors.slate),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
        ),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 50),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
          side: BorderSide(color: Color(0xFFBCECD5)),
        ),
        elevation: 4,
        shadowColor: GameTokens.outline,
        textStyle: const TextStyle(
          fontWeight: FontWeight.w800,
          letterSpacing: .2,
        ),
      ),
    ),
  );

  static const space = 16.0;
  static const sectionGap = 24.0;
  static const cut = 6.0;
  static const label = TextStyle(
    fontFamily: 'monospace',
    fontSize: 11,
    fontWeight: FontWeight.w800,
    letterSpacing: 1.5,
    color: RareRollColors.muted,
  );

  static const heading = TextStyle(
    fontFamily: 'monospace',
    fontWeight: FontWeight.w900,
    letterSpacing: .8,
    color: RareRollColors.cream,
  );
}
