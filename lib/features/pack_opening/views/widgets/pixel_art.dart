import 'package:flutter/material.dart';

import '../../../../core/theme/rare_roll_theme.dart';
import '../../models/card_definition.dart';

/// Original sprites drawn on a fixed 64 × 96 grid without external assets.
class PixelArt extends StatelessWidget {
  const PixelArt({super.key, this.cardArt});
  final CardArt? cardArt;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 2 / 3,
    child: CustomPaint(painter: _PixelPainter(cardArt)),
  );
}

class _PixelPainter extends CustomPainter {
  const _PixelPainter(this.art);
  final CardArt? art;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64, size.height / 96);
    final paint = Paint()..isAntiAlias = false;
    void rect(double x, double y, double w, double h, Color color) {
      paint.color = color;
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), paint);
    }

    rect(6, 6, 56, 90, const Color(0xFF090C14));
    rect(2, 2, 56, 90, RareRollColors.slate);
    rect(
      4,
      4,
      52,
      86,
      art == null ? RareRollColors.mint : RareRollColors.cream,
    );
    rect(6, 12, 48, 68, RareRollColors.panel);
    rect(9, 15, 42, 62, RareRollColors.ink);
    if (art == null) {
      for (var x = 8.0; x < 54; x += 6) {
        rect(x, 5, 2, 6, RareRollColors.panel);
        rect(x, 83, 2, 6, RareRollColors.panel);
      }
      rect(12, 19, 4, 4, RareRollColors.gold);
      rect(44, 64, 4, 4, RareRollColors.gold);
      rect(14, 29, 32, 4, RareRollColors.mint);
      rect(18, 25, 24, 4, RareRollColors.mint);
      rect(18, 33, 24, 4, RareRollColors.mint);
      rect(22, 37, 16, 4, RareRollColors.mint);
      rect(26, 41, 8, 4, RareRollColors.mint);
      rect(22, 29, 16, 4, RareRollColors.cream);
      rect(15, 53, 30, 2, RareRollColors.slate);
      rect(19, 58, 22, 2, RareRollColors.slate);
      rect(23, 69, 14, 3, RareRollColors.gold);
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
  bool shouldRepaint(_PixelPainter oldDelegate) => oldDelegate.art != art;
}
