import 'package:flutter/material.dart';

import '../../../../core/theme/rare_roll_theme.dart';
import '../../models/card_definition.dart';

/// Original sprites drawn on a fixed 64 × 96 grid without external assets.
class PixelArt extends StatelessWidget {
  const PixelArt({
    super.key,
    this.cardArt,
    this.packTierId = 'beginner',
    this.openingProgress = 0,
  });
  final CardArt? cardArt;
  final String packTierId;
  final double openingProgress;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 2 / 3,
    child: CustomPaint(
      painter: _PixelPainter(cardArt, packTierId, openingProgress),
    ),
  );
}

class _PixelPainter extends CustomPainter {
  const _PixelPainter(this.art, this.packTierId, this.openingProgress);
  final CardArt? art;
  final String packTierId;
  final double openingProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final tier = [
      'beginner',
      'basic',
      'advanced',
      'premium',
      'legendary',
    ].indexOf(packTierId).clamp(0, 4);
    final accent = [
      RareRollColors.mint,
      const Color(0xFF74B8ED),
      RareRollColors.coral,
      RareRollColors.cream,
      RareRollColors.gold,
    ][tier];
    canvas.scale(size.width / 64, size.height / 96);
    final paint = Paint()..isAntiAlias = false;
    void rect(double x, double y, double w, double h, Color color) {
      paint.color = color;
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), paint);
    }

    rect(6, 6, 56, 90, const Color(0xFF090C14));
    rect(2, 2, 56, 90, RareRollColors.slate);
    rect(4, 4, 52, 86, art == null ? accent : RareRollColors.cream);
    rect(6, 12, 48, 68, RareRollColors.panel);
    rect(9, 15, 42, 62, RareRollColors.ink);
    if (art == null) {
      // Foil seams and asymmetric highlights keep the wrapper tactile at pixel scale.
      rect(7, 13, 3, 65, accent.withValues(alpha: .3));
      rect(50, 13, 3, 65, accent.withValues(alpha: .15));
      for (var x = 8.0; x < 54; x += 6) {
        rect(x, 5, 2, 6, RareRollColors.panel);
        rect(x, 83, 2, 6, RareRollColors.panel);
      }
      rect(12, 19, 4, 4, RareRollColors.gold);
      rect(44, 64, 4, 4, RareRollColors.gold);
      switch (tier) {
        case 0: // A growing sprout.
          rect(28, 29, 4, 20, accent);
          rect(17, 26, 11, 7, accent);
          rect(32, 22, 11, 7, accent);
          rect(22, 48, 16, 3, RareRollColors.gold);
        case 1: // A compass.
          rect(26, 22, 8, 30, accent);
          rect(15, 33, 30, 8, accent);
          rect(22, 29, 16, 16, RareRollColors.ink);
          rect(27, 32, 6, 10, RareRollColors.cream);
        case 2: // A lightning bolt.
          rect(29, 22, 12, 7, accent);
          rect(25, 29, 12, 7, accent);
          rect(21, 36, 18, 6, accent);
          rect(29, 42, 6, 10, accent);
        case 3: // A three-point crown.
          rect(17, 30, 6, 15, accent);
          rect(27, 24, 6, 21, accent);
          rect(37, 30, 6, 15, accent);
          rect(20, 40, 20, 8, accent);
          rect(22, 50, 16, 3, RareRollColors.gold);
        default: // A sunburst relic.
          rect(24, 26, 12, 22, accent);
          rect(19, 31, 22, 12, accent);
          rect(27, 18, 6, 5, accent);
          rect(27, 51, 6, 5, accent);
          rect(12, 34, 4, 6, accent);
          rect(44, 34, 4, 6, accent);
          rect(27, 34, 6, 6, RareRollColors.cream);
      }
      rect(15, 53, 30, 2, RareRollColors.slate);
      rect(19, 58, 22, 2, RareRollColors.slate);
      rect(23, 69, 14, 3, RareRollColors.gold);
      for (var mark = 0; mark <= tier; mark++) {
        rect(29 - tier * 3.0 + mark * 6, 75, 3, 3, accent);
      }
      // The seam visibly opens as paid progress rises. It never grants a reward.
      if (openingProgress > 0) {
        rect(7, 11, 46 * openingProgress.clamp(0, 1), 2, RareRollColors.cream);
        rect(7, 13, 46 * openingProgress.clamp(0, 1), 1, RareRollColors.ink);
      }
    } else {
      rect(10, 7, 12, 2, RareRollColors.slate);
      rect(10, 84, 32, 2, RareRollColors.slate);
      rect(10, 19, 3, 3, RareRollColors.gold);
      rect(46, 65, 3, 3, RareRollColors.gold);
      switch (art!) {
        case CardArt.sprout:
          rect(28, 38, 4, 26, RareRollColors.mint);
          rect(16, 30, 12, 8, RareRollColors.mint);
          rect(20, 38, 8, 4, RareRollColors.mint);
          rect(32, 26, 12, 8, RareRollColors.mint);
          rect(32, 34, 8, 4, RareRollColors.mint);
          rect(20, 60, 20, 4, RareRollColors.coral);
          rect(24, 64, 12, 8, RareRollColors.coral);
        case CardArt.moon:
          rect(24, 25, 16, 4, RareRollColors.gold);
          rect(20, 29, 20, 4, RareRollColors.gold);
          rect(16, 33, 24, 20, RareRollColors.gold);
          rect(20, 53, 20, 4, RareRollColors.gold);
          rect(24, 57, 16, 4, RareRollColors.gold);
          rect(32, 29, 12, 20, RareRollColors.ink);
          rect(28, 33, 8, 12, RareRollColors.ink);
          rect(40, 64, 4, 4, RareRollColors.cream);
        case CardArt.ember:
          rect(28, 25, 8, 12, RareRollColors.coral);
          rect(24, 37, 16, 8, RareRollColors.coral);
          rect(20, 45, 24, 16, RareRollColors.coral);
          rect(24, 61, 16, 4, RareRollColors.coral);
          rect(28, 45, 8, 16, RareRollColors.gold);
          rect(24, 69, 16, 3, RareRollColors.slate);
      }
    }
  }

  @override
  bool shouldRepaint(_PixelPainter oldDelegate) =>
      oldDelegate.art != art ||
      oldDelegate.packTierId != packTierId ||
      oldDelegate.openingProgress != openingProgress;
}
