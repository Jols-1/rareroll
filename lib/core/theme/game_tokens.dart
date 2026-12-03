import 'package:flutter/material.dart';

/// Shared materials and geometry for the portrait game world.
abstract final class GameTokens {
  static const wood = Color(0xFF795039);
  static const woodLight = Color(0xFF8A5D3D);
  static const woodDark = Color(0xFF472E28);
  static const outline = Color(0xFF241E24);
  static const paper = Color(0xFFFFE6B0);
  static const gold = Color(0xFFFFC45F);
  static const teal = Color(0xFF70D9BF);
  static const hud = Color(0xFF262D36);
  static const quiet = Color(0xFFD1C3AE);
  static const purchase = Color(0xFF9BCD72);
  static const information = Color(0xFF8AC7DE);
  static const unavailable = Color(0xFF53585C);
  static const mat = Color(0xFF29464A);
  static const matInset = Color(0xFF20383D);
  static const outlineWidth = 3.0;
  static const bevel = 3.0;
  static const buttonDepth = 5.0;
  static const pixel = 2.0;
  static const cut = 5.0;
  static const displayFont = 'LilitaOne';
  static const counter = TextStyle(
    fontFamily: displayFont,
    fontSize: 26,
    height: 1.1,
    color: gold,
    shadows: [Shadow(color: outline, offset: Offset(0, 2))],
  );
  static const action = TextStyle(
    fontFamily: displayFont,
    fontSize: 17,
    height: 1.1,
  );
  static const inset = 16.0;
  static const gap = 12.0;
  static const hudHeight = 66.0;
  static const dockHeight = 76.0;
  static const packCenterY = .405;
  static const title = TextStyle(
    fontFamily: displayFont,
    fontSize: 28,
    fontWeight: FontWeight.w400,
    height: 1.05,
    letterSpacing: -.8,
    color: paper,
    shadows: [Shadow(color: outline, offset: Offset(0, 3))],
  );
  static const eyebrow = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w900,
    letterSpacing: .8,
    color: paper,
  );
  static const shadow = BoxShadow(color: outline, offset: Offset(0, 4));
}

/// Compact counters share one format; purchase prices can retain exact values.
abstract final class GameNumbers {
  /// Current upgrade rates use eighths, so three decimals retain exact benefits.
  static String progressRate(double value) =>
      value.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
  static String compact(int value) {
    const units = [
      (1000000000000, 'T'),
      (1000000000, 'B'),
      (1000000, 'M'),
      (1000, 'K'),
    ];
    for (final (size, suffix) in units) {
      if (value.abs() >= size) {
        final raw = value / size;
        final scaled = raw.abs() < 100
            ? (raw * 10).truncate() / 10
            : raw.truncateToDouble();
        return '${scaled.toStringAsFixed(scaled.abs() < 100 ? 1 : 0).replaceFirst(RegExp(r'\.0$'), '')}$suffix';
      }
    }
    return '$value';
  }
}
