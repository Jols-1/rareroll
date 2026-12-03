import 'package:flutter/material.dart';

import '../../../../core/theme/rare_roll_theme.dart';
import '../../../../core/theme/game_tokens.dart';

/// Static opening plane. Its geometry never depends on the paid queue or rewards.
class GameOpeningMat extends StatelessWidget {
  const GameOpeningMat({super.key});
  @override
  Widget build(BuildContext context) => const IgnorePointer(
    child: ExcludeSemantics(
      child: RepaintBoundary(child: CustomPaint(painter: _OpeningMatPainter())),
    ),
  );
}

class _OpeningMatPainter extends CustomPainter {
  const _OpeningMatPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    Path rim(double inset) => Path()
      ..moveTo(18 + inset, inset)
      ..lineTo(size.width - 18 - inset, inset)
      ..lineTo(size.width - inset, 14 + inset)
      ..lineTo(size.width - inset, size.height - 14 - inset)
      ..lineTo(size.width - 18 - inset, size.height - inset)
      ..lineTo(18 + inset, size.height - inset)
      ..lineTo(inset, size.height - 14 - inset)
      ..lineTo(inset, 14 + inset)
      ..close();
    canvas.save();
    canvas.translate(3, 6);
    canvas.drawPath(rim(0), p..color = const Color(0x55302122));
    canvas.restore();
    canvas.drawPath(rim(0), p..color = GameTokens.outline);
    canvas.drawPath(rim(3), p..color = const Color(0xFF698077));
    canvas.drawPath(rim(6), p..color = GameTokens.matInset);
    canvas.save();
    canvas.translate(0, 3);
    canvas.drawPath(rim(9), p..color = GameTokens.mat);
    canvas.restore();
    // Quiet woven pixels and stitched corner brackets, all on one base grid.
    p.color = const Color(0xFF304F50);
    for (var x = 20.0; x < size.width - 20; x += 16) {
      for (var y = 24.0; y < size.height - 20; y += 16) {
        canvas.drawRect(Rect.fromLTWH(x, y, 2, 2), p);
      }
    }
    p.color = const Color(0xFF7E9684);
    for (final x in [18.0, size.width - 36]) {
      for (final y in [20.0, size.height - 24]) {
        canvas.drawRect(Rect.fromLTWH(x, y, 18, 2), p);
      }
    }
  }

  @override
  bool shouldRepaint(_OpeningMatPainter oldDelegate) => false;
}

class GameCoinMark extends StatelessWidget {
  const GameCoinMark({super.key});
  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: SizedBox(
      width: 28,
      height: 28,
      child: CustomPaint(painter: _CoinPainter()),
    ),
  );
}

class _CoinPainter extends CustomPainter {
  const _CoinPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 16, size.height / 16);
    final paint = Paint()..isAntiAlias = false;
    void rect(double x, double y, double w, double h, Color color) {
      paint.color = color;
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), paint);
    }

    rect(4, 1, 8, 14, RareRollColors.brass);
    rect(2, 3, 12, 10, RareRollColors.brass);
    rect(1, 5, 14, 6, RareRollColors.brass);
    rect(4, 2, 8, 11, RareRollColors.gold);
    rect(3, 4, 10, 7, RareRollColors.gold);
    rect(5, 3, 5, 2, RareRollColors.cream);
    rect(6, 6, 4, 5, RareRollColors.brass);
    rect(7, 6, 2, 4, RareRollColors.cream);
  }

  @override
  bool shouldRepaint(_CoinPainter oldDelegate) => false;
}
