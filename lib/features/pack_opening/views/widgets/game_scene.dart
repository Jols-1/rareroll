import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../models/world_config.dart';

import '../../../../core/theme/game_tokens.dart';

enum GameLocation { table, shop, workshop, archive, helpers }

extension GameLocationStyle on GameLocation {
  Color get accent => switch (this) {
    GameLocation.table => GameTokens.gold,
    GameLocation.shop => const Color(0xFFFFCA79),
    GameLocation.workshop => const Color(0xFF8EDDD1),
    GameLocation.archive => const Color(0xFFB9B5F0),
    GameLocation.helpers => GameTokens.gold,
  };
}

/// Original, static, code-painted scenery. No image downloads or live filters.
class GameScene extends StatelessWidget {
  const GameScene({
    super.key,
    required this.location,
    required this.child,
    this.showTableDepth = false,
    this.world,
  });
  final GameLocation location;
  final WorldDefinition? world;
  final Widget child;
  final bool showTableDepth;
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Positioned.fill(
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _ScenePainter(
                  location,
                  showTableDepth: showTableDepth,
                  bottomInset: MediaQuery.paddingOf(context).bottom,
                ),
              ),
            ),
          ),
        ),
      ),
      if (world?.imageBytes != null || world?.assetPath != null)
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: RepaintBoundary(
                child: Opacity(
                  opacity: .18,
                  child: world!.imageBytes != null
                      ? Image.memory(
                          world!.imageBytes!,
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        )
                      : SvgPicture.asset(world!.assetPath!, fit: BoxFit.cover),
                ),
              ),
            ),
          ),
        ),
      child,
    ],
  );
}

/// A view into each room remains visible above its scrollable game inventory.
class SceneHeading extends StatelessWidget {
  const SceneHeading({
    super.key,
    required this.location,
    required this.title,
    required this.subtitle,
    required this.number,
  });
  final GameLocation location;
  final String title, subtitle, number;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 116,
          child: Stack(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  width: 150,
                  height: 104,
                  child: ExcludeSemantics(
                    child: CustomPaint(painter: _RoomPropPainter(location)),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomLeft,
                child: Text(
                  number,
                  style: GameTokens.eyebrow.copyWith(color: location.accent),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(title, style: GameTokens.title.copyWith(fontSize: 32)),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: const TextStyle(color: GameTokens.quiet, fontSize: 13),
        ),
      ],
    ),
  );
}

class _ScenePainter extends CustomPainter {
  const _ScenePainter(
    this.location, {
    this.showTableDepth = false,
    this.bottomInset = 0,
  });
  final GameLocation location;
  final bool showTableDepth;
  final double bottomInset;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final paint = Paint()..isAntiAlias = false;
    void box(double x, double y, double width, double height, Color color) {
      paint.color = color;
      canvas.drawRect(Rect.fromLTWH(x, y, width, height), paint);
    }

    if (location == GameLocation.table) {
      final front = h - GameTokens.dockHeight - bottomInset - 102;
      if (showTableDepth) {
        // Only the scenery tilts. Gameplay and touch anchors stay in screen space.
        paint.shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [GameTokens.outline, Color(0xFF39322E)],
        ).createShader(Offset.zero & size);
        canvas.drawRect(Offset.zero & size, paint);
        paint.shader = null;
        for (var i = 0; i < 5; i++) {
          box(0, front + 24 + i * 24, w, 1, const Color(0xFF463B32));
        }
        final shadow = Path()
          ..moveTo(-36, front + 12)
          ..lineTo(w + 8, front + 26)
          ..lineTo(w + 8, front + 36)
          ..lineTo(-36, front + 22)
          ..close();
        paint.color = const Color(0x55201A18);
        canvas.drawPath(shadow, paint);
        // One supporting leg, exposed below the near-right table edge.
        final legBottom = h - GameTokens.dockHeight - bottomInset + 8;
        final leg = Path()
          ..moveTo(w - 52, front + 12)
          ..lineTo(w - 23, front + 13)
          ..lineTo(w - 25, legBottom)
          ..lineTo(w - 46, legBottom)
          ..close();
        paint.color = GameTokens.wood;
        canvas.drawPath(leg, paint);
        final legSide = Path()
          ..moveTo(w - 30, front + 13)
          ..lineTo(w - 23, front + 13)
          ..lineTo(w - 25, legBottom)
          ..lineTo(w - 32, legBottom)
          ..close();
        paint.color = GameTokens.woodDark;
        canvas.drawPath(legSide, paint);
        box(
          w - 43,
          front + 25,
          2,
          legBottom - front - 28,
          const Color(0xFFAB7B50),
        );
        final top = Path()
          ..moveTo(-24, -10)
          ..lineTo(w - 12, -10)
          ..lineTo(w + 8, front + 8)
          ..lineTo(-36, front - 6)
          ..close();
        canvas.save();
        canvas.clipPath(top);
        final perspective = Matrix4.identity()
          ..setEntry(0, 0, .95)
          ..setEntry(0, 3, w * .025)
          ..setEntry(1, 1, .97)
          ..setEntry(3, 1, -.00012);
        canvas.transform(perspective.storage);
      }
      box(0, 0, w, h, GameTokens.wood);
      // Broad alternating boards, interrupted grain and inset nail heads.
      for (var i = 0; i < 8; i++) {
        final x = i * w / 7;
        box(
          x,
          0,
          w / 7 - 2,
          h,
          i.isEven ? GameTokens.woodLight : GameTokens.wood,
        );
        box(x, 0, 2, h, GameTokens.woodDark);
        box(x + 3, 0, 1, h, const Color(0xFFB17E52));
        for (var j = 0; j < 14; j++) {
          final y = (j * 79.0 + i * 37) % h;
          final gx = x + 9 + (j * 13 % 25);
          box(gx, y, 1, 18 + j % 4 * 8, const Color(0xFF825337));
          if (j.isEven) box(gx + 5, y + 12, 1, 28, const Color(0xFFAA7750));
        }
        for (final y in [90.0, h - 100]) {
          box(x + 10, y, 4, 4, GameTokens.woodDark);
          box(x + 10, y, 3, 1, const Color(0xFFC59A69));
        }
      }
      // Quiet warm light over the interaction plane, darker table edges.
      paint.shader = RadialGradient(
        colors: [const Color(0x00FFE6B0), const Color(0x80251C22)],
        radius: .85,
        center: const Alignment(0, -.1),
      ).createShader(Offset.zero & size);
      canvas.drawRect(Offset.zero & size, paint);
      paint.shader = null;
      box(0, 0, 8, h, GameTokens.outline);
      box(w - 8, 0, 8, h, GameTokens.outline);
      box(8, 0, 3, h, const Color(0xFFBE8B56));
      box(w - 11, 0, 3, h, const Color(0xFFBE8B56));
      // Paper corner and a resting pencil stay at the scene's edge.
      canvas.save();
      canvas.translate(-18, h * .69);
      canvas.rotate(-.16);
      box(0, 3, 63, 91, GameTokens.woodDark);
      box(0, 0, 59, 86, const Color(0xFFB99A6E));
      for (var i = 0; i < 5; i++) {
        box(12, 20 + i * 10, 30, 2, const Color(0xFF95764F));
      }
      box(48, 7, 5, 70, const Color(0xFFDFAC55));
      canvas.restore();
      // Round cup, seen from directly above, kept well outside the target.
      final cup = Offset(w - 32, h * .20);
      paint.color = const Color(0x55302023);
      canvas.drawCircle(cup + const Offset(3, 5), 27, paint);
      paint.color = const Color(0xFFB99B76);
      canvas.drawCircle(cup, 23, paint);
      paint.color = GameTokens.woodDark;
      canvas.drawCircle(cup, 17, paint);
      paint.color = const Color(0xFF6C4532);
      canvas.drawCircle(cup - const Offset(2, 2), 13, paint);
      box(w - 12, cup.dy - 8, 10, 17, const Color(0xFFB99B76));
      if (showTableDepth) {
        canvas.restore();
        final apron = Path()
          ..moveTo(-36, front - 6)
          ..lineTo(w + 8, front + 8)
          ..lineTo(w + 8, front + 36)
          ..lineTo(-36, front + 23)
          ..close();
        paint.shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [GameTokens.woodLight, GameTokens.woodDark],
        ).createShader(Rect.fromLTWH(0, front - 6, w, 42));
        canvas.drawPath(apron, paint);
        paint.shader = null;
        paint
          ..color = const Color(0xFFB58655)
          ..strokeWidth = 2;
        canvas.drawLine(
          Offset(-36, front - 6),
          Offset(w + 8, front + 8),
          paint,
        );
      }
      return;
    }
    final wall = switch (location) {
      GameLocation.shop => const Color(0xFF42332E),
      GameLocation.workshop => const Color(0xFF253C42),
      GameLocation.archive => const Color(0xFF343044),
      _ => const Color(0xFF303139),
    };
    box(0, 0, w, h, wall);
    if (location == GameLocation.shop) {
      // Quiet timber shop fittings behind the actual merchandise shelf bays.
      for (var x = 18.0; x < w - 18; x += 44) {
        box(x, 66, 42, h - 66, const Color(0xFF423129));
        box(x, 66, 2, h - 66, GameTokens.woodDark);
        box(x + 3, 66, 1, h - 66, const Color(0xFF533D30));
      }
      box(18, 68, w - 36, 5, GameTokens.woodDark);
      box(18, h - 135, w - 36, 9, GameTokens.wood);
      box(18, h - 135, w - 36, 2, GameTokens.woodLight);
      for (var x = 22.0; x < w - 40; x += 68) {
        box(x, h - 120, 60, 32, GameTokens.woodDark);
        box(x + 25, h - 111, 10, 3, GameTokens.quiet.withValues(alpha: .35));
      }
    } else if (location == GameLocation.workshop) {
      // Pegboard holes, steel uprights and bench drawers share the scene scale.
      for (var x = 24.0; x < w - 20; x += 18) {
        for (var y = 84.0; y < h - 135; y += 18) {
          box(x, y, 2, 2, GameTokens.outline.withValues(alpha: .45));
          box(x, y + 2, 2, 1, GameTokens.quiet.withValues(alpha: .08));
        }
      }
      box(18, 68, w - 36, 4, const Color(0xFF425A60));
      box(18, h - 135, w - 36, 10, GameTokens.wood);
      box(18, h - 135, w - 36, 2, GameTokens.woodLight);
      box(23, h - 122, 9, 70, GameTokens.outline);
      box(w - 32, h - 122, 9, 70, GameTokens.outline);
    } else if (location == GameLocation.archive) {
      // Quiet binder shelves and catalogue drawers frame the album pockets.
      for (var y = 83.0; y < h - 120; y += 142) {
        box(18, y, w - 36, 91, const Color(0xFF302A39));
        box(18, y + 91, w - 36, 6, GameTokens.woodDark);
        box(18, y + 91, w - 36, 2, GameTokens.woodLight);
        for (final x in [23.0, w - 35]) {
          box(x, y + 13, 9, 67, const Color(0xFF63506A));
          box(x + 2, y + 24, 5, 4, GameTokens.quiet);
          box(x + 2, y + 65, 5, 4, GameTokens.outline);
        }
      }
      box(18, h - 120, w - 36, 31, GameTokens.woodDark);
      for (var x = 24.0; x < w - 60; x += 74) {
        box(x, h - 115, 64, 23, GameTokens.wood);
        box(x + 24, h - 108, 16, 5, GameTokens.quiet);
      }
    } else {
      // Reinforced vault panels. Thin metal rails stay behind the displays.
      for (var y = 80.0; y < h; y += 126) {
        box(19, y, w - 38, 119, const Color(0xFF2B3037));
        box(19, y, w - 38, 2, const Color(0xFF5A5250));
        box(24, y + 7, 3, 3, GameTokens.woodLight);
        box(w - 27, y + 7, 3, 3, GameTokens.woodLight);
      }
      for (final x in [18.0, w - 23]) {
        box(x, 68, 5, h - 68, GameTokens.woodDark);
        box(x, 68, 1, h - 68, GameTokens.gold.withValues(alpha: .5));
      }
    }
    // Structural room edges and a floor establish a world behind the inventory.
    for (final x in [0.0, w - 17]) {
      box(x, 0, 17, h, GameTokens.outline);
      box(x + 4, 0, 3, h, location.accent.withValues(alpha: .16));
    }
    for (var i = 0; i < 6; i++) {
      box(17, h - 180 + i * 32, w - 34, 30, wall.withValues(alpha: .7));
      box(
        17,
        h - 150 + i * 32,
        w - 34,
        2,
        GameTokens.outline.withValues(alpha: .3),
      );
    }
    paint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        location.accent.withValues(alpha: .07),
        Colors.transparent,
        const Color(0x88201C25),
      ],
    ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, paint);
    paint.shader = null;
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.location != location ||
      old.showTableDepth != showTableDepth ||
      old.bottomInset != bottomInset;
}

class _RoomPropPainter extends CustomPainter {
  const _RoomPropPainter(this.location);
  final GameLocation location;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 150, size.height / 104);
    final p = Paint()..isAntiAlias = false;
    void r(double x, double y, double w, double h, Color c) {
      p.color = c;
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), p);
    }

    const dark = GameTokens.outline;
    final accent = location.accent;
    r(8, 93, 134, 7, dark);
    switch (location) {
      case GameLocation.shop:
        r(16, 32, 118, 60, dark);
        r(22, 34, 106, 54, GameTokens.wood);
        r(12, 18, 126, 22, dark);
        for (var i = 0; i < 7; i++) {
          r(
            15 + i * 17,
            21,
            17,
            19,
            i.isEven ? const Color(0xFFD27758) : GameTokens.paper,
          );
          r(
            15 + i * 17,
            38,
            17,
            5,
            i.isEven ? const Color(0xFF99523E) : const Color(0xFFC7AD7D),
          );
        }
        r(24, 61, 103, 7, dark);
        for (var i = 0; i < 4; i++) {
          r(30 + i * 23, 47, 15, 25, dark);
          r(32 + i * 23, 49, 11, 20, i.isEven ? accent : GameTokens.teal);
          r(35 + i * 23, 54, 5, 9, dark);
        }
        r(24, 76, 103, 9, GameTokens.woodLight);
      case GameLocation.workshop:
        r(18, 15, 110, 53, dark);
        r(22, 19, 102, 45, const Color(0xFF35535A));
        for (var i = 0; i < 5; i++) {
          r(32 + i * 18, 24, 2, 33, accent.withValues(alpha: .2));
        }
        r(12, 69, 126, 12, GameTokens.woodLight);
        r(19, 81, 9, 15, dark);
        r(122, 81, 9, 15, dark);
        r(39, 41, 17, 31, accent);
        r(34, 37, 27, 9, accent);
        r(44, 48, 7, 20, dark);
        r(82, 45, 30, 25, dark);
        r(86, 49, 22, 13, const Color(0xFFBD985A));
        r(92, 34, 10, 14, accent);
        r(90, 28, 14, 9, accent);
        r(66, 64, 9, 6, accent);
      case GameLocation.archive:
        r(16, 12, 118, 82, dark);
        r(21, 17, 108, 72, const Color(0xFF63506A));
        for (var row = 0; row < 2; row++) {
          for (var i = 0; i < 7; i++) {
            final x = 27 + i * 14.0, y = 23 + row * 34.0;
            r(
              x,
              y,
              11,
              25,
              i % 3 == 0
                  ? accent
                  : i.isEven
                  ? const Color(0xFFB48669)
                  : const Color(0xFF70948B),
            );
            r(x + 3, y + 4, 5, 2, GameTokens.paper);
            r(x + 3, y + 18, 5, 2, dark);
          }
          r(21, 49 + row * 34, 108, 5, dark);
        }
      case GameLocation.helpers:
        // A protected card display replaces the old character illustration.
        r(25, 11, 100, 79, dark);
        r(29, 15, 92, 71, GameTokens.woodLight);
        r(33, 19, 84, 63, GameTokens.hud);
        r(54, 23, 43, 53, GameTokens.gold);
        r(58, 27, 35, 45, GameTokens.matInset);
        r(70, 36, 11, 22, GameTokens.paper);
        r(65, 44, 21, 6, GameTokens.gold);
        r(65, 64, 21, 3, GameTokens.gold);
        r(29, 84, 92, 5, GameTokens.gold);
        r(38, 90, 74, 5, dark);
      case GameLocation.table:
        for (var i = 0; i < 3; i++) {
          canvas.save();
          canvas.translate(44 + i * 24.0, 30);
          canvas.rotate((i - 1) * .17);
          r(0, 0, 43, 61, dark);
          r(3, 3, 37, 55, i == 1 ? GameTokens.teal : GameTokens.gold);
          r(7, 10, 29, 42, GameTokens.hud);
          r(18, 22, 8, 17, GameTokens.gold);
          canvas.restore();
        }
    }
  }

  @override
  bool shouldRepaint(_RoomPropPainter old) => old.location != location;
}

/// A single illustrated icon family for the HUD and the room dock.
class GameRoomIcon extends StatelessWidget {
  const GameRoomIcon({super.key, required this.location, this.size = 34});
  final GameLocation location;
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: ExcludeSemantics(
      child: CustomPaint(painter: _RoomPropPainter(location)),
    ),
  );
}
