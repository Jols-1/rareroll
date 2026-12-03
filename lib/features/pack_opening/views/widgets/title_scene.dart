import 'package:flutter/material.dart';

import '../../../../core/theme/game_motion.dart';
import '../../../../core/theme/game_tokens.dart';
import '../../models/card_definition.dart';
import 'pixel_art.dart';

/// Original block-letter sign, shared by startup and the title room.
class RareRollLogo extends StatelessWidget {
  const RareRollLogo({super.key});
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'RareRoll',
    image: true,
    child: const ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: 3.9,
        child: RepaintBoundary(child: CustomPaint(painter: _LogoPainter())),
      ),
    ),
  );
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter();
  static const letters = {
    'R': ['11110', '10001', '10001', '11110', '10100', '10010', '10001'],
    'A': ['01110', '10001', '10001', '11111', '10001', '10001', '10001'],
    'E': ['11111', '10000', '10000', '11110', '10000', '10000', '11111'],
    'O': ['01110', '10001', '10001', '10001', '10001', '10001', '01110'],
    'L': ['10000', '10000', '10000', '10000', '10000', '10000', '11111'],
  };
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 51, s.height / 13);
    final p = Paint()..isAntiAlias = false;
    void r(double x, double y, double w, double h, Color col) {
      p.color = col;
      c.drawRect(Rect.fromLTWH(x, y, w, h), p);
    }

    const word = 'RAREROLL';
    for (var pass = 0; pass < 3; pass++) {
      for (var i = 0; i < word.length; i++) {
        final glyph = letters[word[i]]!;
        for (var y = 0; y < 7; y++) {
          for (var x = 0; x < 5; x++) {
            if (glyph[y][x] != '1') continue;
            final px = 2 + i * 6.0 + x, py = 2 + y.toDouble();
            if (pass == 0) {
              r(px - .6, py - .5, 2.2, 3.2, GameTokens.outline);
            } else if (pass == 1) {
              r(px, py + 1, 1, 1, GameTokens.woodDark);
            } else {
              r(px, py, 1, 1, i < 4 ? GameTokens.paper : GameTokens.gold);
              r(px, py, 1, .18, i < 4 ? Colors.white : GameTokens.paper);
            }
          }
        }
      }
    }
    r(3, 11, 44, 1, GameTokens.outline);
    r(3, 10.6, 14, .4, GameTokens.teal);
    r(33, 10.6, 14, .4, GameTokens.gold);
  }

  @override
  bool shouldRepaint(_LogoPainter old) => false;
}

/// Counter display uses existing pack/card sprites without altering game art.
class TitleDisplay extends StatelessWidget {
  const TitleDisplay({super.key});
  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: RepaintBoundary(
      child: SizedBox(
        height: 206,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              left: 8,
              right: 8,
              bottom: 0,
              height: 20,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: GameTokens.woodDark,
                  border: Border(
                    top: BorderSide(color: GameTokens.woodLight, width: 4),
                    bottom: BorderSide(color: GameTokens.outline, width: 7),
                  ),
                ),
              ),
            ),
            _DisplayCard(
              offset: Offset(-79, -1),
              angle: -.15,
              art: CardArt.sprout,
            ),
            _DisplayCard(offset: Offset(79, -1), angle: .15, art: CardArt.moon),
            Positioned(
              bottom: 12,
              child: SizedBox(
                width: 100,
                height: 154,
                child: PixelArt(packTierId: 'legendary'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _DisplayCard extends StatelessWidget {
  const _DisplayCard({
    required this.offset,
    required this.angle,
    required this.art,
  });
  final Offset offset;
  final double angle;
  final CardArt art;
  @override
  Widget build(BuildContext context) => Transform.translate(
    offset: offset,
    child: Transform.rotate(
      angle: angle,
      child: Container(
        width: 92,
        height: 142,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: GameTokens.paper,
          border: Border.all(color: GameTokens.outline, width: 3),
          boxShadow: const [GameTokens.shadow],
        ),
        child: Column(
          children: [
            Container(height: 4, color: GameTokens.woodLight),
            const SizedBox(height: 8),
            Expanded(child: PixelArt(cardArt: art)),
            const SizedBox(height: 8),
            Container(width: 38, height: 3, color: GameTokens.woodDark),
          ],
        ),
      ),
    ),
  );
}

class TitleScene extends StatelessWidget {
  const TitleScene({super.key, required this.child, this.showLamp = true});
  final Widget child;
  final bool showLamp;
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const Positioned.fill(
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: RepaintBoundary(
              child: CustomPaint(painter: _TitleRoomPainter()),
            ),
          ),
        ),
      ),
      // One finite lamplight entrance; the title is completely still at rest.
      if (showLamp)
        Positioned(
          top: 18,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: TweenAnimationBuilder<double>(
                duration: GameMotion.enabled(context)
                    ? GameMotion.titleEntrance
                    : Duration.zero,
                tween: Tween(begin: .35, end: 1),
                builder: (context, value, _) => Opacity(
                  opacity: value,
                  child: const Center(
                    child: SizedBox(
                      width: 54,
                      height: 22,
                      child: CustomPaint(painter: _LampPainter()),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      child,
    ],
  );
}

class _LampPainter extends CustomPainter {
  const _LampPainter();
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..isAntiAlias = false
      ..color = GameTokens.outline;
    c.drawRect(const Rect.fromLTWH(22, 0, 10, 6), p);
    p.color = GameTokens.woodLight;
    c.drawRect(const Rect.fromLTWH(10, 6, 34, 7), p);
    p.color = GameTokens.gold;
    c.drawRect(const Rect.fromLTWH(4, 13, 46, 4), p);
    p.color = GameTokens.paper;
    c.drawRect(const Rect.fromLTWH(10, 17, 34, 3), p);
  }

  @override
  bool shouldRepaint(_LampPainter old) => false;
}

class _TitleRoomPainter extends CustomPainter {
  const _TitleRoomPainter();
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..isAntiAlias = false;
    void r(double x, double y, double w, double h, Color col) {
      p.color = col;
      c.drawRect(Rect.fromLTWH(x, y, w, h), p);
    }

    r(0, 0, s.width, s.height, GameTokens.matInset);
    for (var x = 0.0; x < s.width; x += 44) {
      r(x, 0, 2, s.height, GameTokens.outline.withValues(alpha: .35));
      r(x + 3, 0, 1, s.height, GameTokens.paper.withValues(alpha: .03));
    }
    for (final x in [9.0, s.width - 19]) {
      r(x, 0, 10, s.height, GameTokens.outline);
      r(x + 2, 0, 2, s.height, GameTokens.woodLight);
    }
    r(19, 50, s.width - 38, 7, GameTokens.outline);
    r(19, 50, s.width - 38, 2, GameTokens.woodLight);
    final y = s.height * .61;
    r(19, y, s.width - 38, 9, GameTokens.woodDark);
    r(19, y, s.width - 38, 2, GameTokens.woodLight);
    r(19, s.height - 38, s.width - 38, 38, GameTokens.woodDark);
    for (var x = 24.0; x < s.width - 24; x += 63) {
      r(x, s.height - 30, 55, 23, GameTokens.wood);
      r(x + 21, s.height - 24, 12, 3, GameTokens.quiet);
    }
    r(29, 71, 12, 39, GameTokens.woodDark);
    r(32, 75, 6, 26, GameTokens.teal);
    r(s.width - 41, 71, 12, 39, GameTokens.woodDark);
    r(s.width - 38, 75, 6, 26, GameTokens.gold);
  }

  @override
  bool shouldRepaint(_TitleRoomPainter old) => false;
}
