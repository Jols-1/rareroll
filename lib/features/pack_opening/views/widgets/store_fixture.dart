import 'package:flutter/material.dart';

import '../../../../core/theme/game_tokens.dart';
import 'game_scene.dart';

/// Physical merchandise shelves / equipment trays use the existing game materials.

class StoreFixture extends StatelessWidget {
  const StoreFixture({super.key, required this.child, this.workshop = false});
  final Widget child;
  final bool workshop;
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _FixturePainter(workshop),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
      child: child,
    ),
  );
}

class _FixturePainter extends CustomPainter {
  const _FixturePainter(this.workshop);
  final bool workshop;
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..isAntiAlias = false;
    void r(double x, double y, double w, double h, Color color) {
      p.color = color;
      c.drawRect(Rect.fromLTWH(x, y, w, h), p);
    }

    r(0, 0, s.width, s.height, GameTokens.outline);
    r(
      3,
      3,
      s.width - 6,
      s.height - 6,
      workshop ? GameTokens.hud : GameTokens.woodDark,
    );
    r(
      6,
      6,
      s.width - 12,
      s.height - 19,
      workshop ? const Color(0xFF293D43) : const Color(0xFF382D29),
    );
    r(
      3,
      3,
      s.width - 6,
      3,
      workshop ? const Color(0xFF667B7D) : GameTokens.woodLight,
    );
    r(
      3,
      6,
      3,
      s.height - 9,
      workshop ? const Color(0xFF425A60) : GameTokens.wood,
    );
    r(
      3,
      s.height - 13,
      s.width - 6,
      9,
      workshop ? const Color(0xFF425A60) : GameTokens.wood,
    );
    r(
      3,
      s.height - 13,
      s.width - 6,
      2,
      workshop ? const Color(0xFF6E8585) : GameTokens.woodLight,
    );
    if (!workshop) {
      for (var i = 0; i < 3; i++) {
        r(19 + i * 97, s.height - 8, 37, 1, GameTokens.woodDark);
      }
    }
    for (final x in [7.0, s.width - 10]) {
      r(x, 7, 3, 3, GameTokens.quiet.withValues(alpha: .4));
      r(x, s.height - 9, 3, 3, GameTokens.outline);
    }
  }

  @override
  bool shouldRepaint(_FixturePainter old) => old.workshop != workshop;
}

class StoreRoomHeading extends StatelessWidget {
  const StoreRoomHeading({
    super.key,
    required this.location,
    required this.title,
    required this.subtitle,
  });
  final GameLocation location;
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: MediaQuery.textScalerOf(context).scale(12) > 16 ? 210 : 112,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Text(
                      location == GameLocation.shop
                          ? '01 / PACK MERCHANT'
                          : '02 / EQUIPMENT',
                      style: GameTokens.eyebrow.copyWith(
                        fontSize: 10,
                        color: location.accent,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      style: GameTokens.title.copyWith(
                        fontSize:
                            MediaQuery.textScalerOf(context).scale(12) > 16
                            ? 24
                            : 28,
                      ),
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: MediaQuery.textScalerOf(context).scale(12) > 16
                    ? 70
                    : 116,
                height: 100,
                child: ExcludeSemantics(
                  child: RepaintBoundary(
                    child: CustomPaint(painter: _StorePropPainter(location)),
                  ),
                ),
              ),
            ],
          ),
        ),
        Text(
          subtitle,
          style: const TextStyle(color: GameTokens.quiet, fontSize: 12),
        ),
      ],
    ),
  );
}

class _StorePropPainter extends CustomPainter {
  const _StorePropPainter(this.location);
  final GameLocation location;
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 116, s.height / 100);
    final p = Paint()..isAntiAlias = false;
    void r(double x, double y, double w, double h, Color color) {
      p.color = color;
      c.drawRect(Rect.fromLTWH(x, y, w, h), p);
    }

    const dark = GameTokens.outline;
    if (location == GameLocation.shop) {
      r(3, 77, 110, 18, dark);
      r(6, 80, 104, 11, GameTokens.wood);
      r(6, 80, 104, 3, GameTokens.woodLight);
      r(12, 49, 26, 29, dark);
      r(15, 52, 20, 24, GameTokens.teal);
      r(18, 56, 14, 12, GameTokens.hud);
      r(22, 58, 6, 8, GameTokens.gold);
      r(44, 59, 22, 19, dark);
      r(47, 62, 16, 13, GameTokens.gold);
      r(49, 65, 12, 3, GameTokens.woodDark);
      r(68, 40, 38, 38, dark);
      r(71, 43, 32, 30, GameTokens.unavailable);
      r(76, 47, 22, 12, dark);
      r(79, 50, 16, 6, GameTokens.purchase);
      for (var i = 0; i < 3; i++) {
        for (var j = 0; j < 2; j++) {
          r(77 + i * 7, 63 + j * 5, 4, 3, GameTokens.paper);
        }
      }
      r(74, 26, 4, 17, dark);
      r(67, 17, 23, 13, dark);
      r(70, 20, 17, 7, GameTokens.paper);
      r(14, 25, 31, 4, GameTokens.woodLight);
      r(16, 11, 11, 14, GameTokens.woodDark);
      r(19, 14, 5, 8, GameTokens.gold);
      r(31, 6, 11, 19, GameTokens.woodDark);
      r(34, 9, 5, 13, GameTokens.teal);
    } else {
      r(8, 9, 96, 64, dark);
      r(11, 12, 90, 58, GameTokens.matInset);
      for (var x = 18.0; x < 98; x += 12) {
        for (var y = 18.0; y < 66; y += 12) {
          r(x, y, 2, 2, GameTokens.unavailable);
        }
      }
      r(18, 24, 37, 39, GameTokens.information);
      r(21, 27, 31, 33, GameTokens.mat);
      r(26, 33, 18, 2, GameTokens.information);
      r(30, 39, 14, 13, GameTokens.information);
      r(33, 42, 8, 7, GameTokens.mat);
      r(24, 56, 17, 1, GameTokens.information);
      r(65, 18, 5, 39, GameTokens.wood);
      r(58, 21, 20, 8, GameTokens.quiet);
      r(58, 21, 20, 2, GameTokens.paper);
      r(87, 28, 5, 29, GameTokens.gold);
      r(82, 23, 15, 11, GameTokens.unavailable);
      r(86, 21, 7, 9, GameTokens.matInset);
      r(4, 75, 108, 15, dark);
      r(7, 77, 102, 9, GameTokens.woodLight);
      r(11, 90, 9, 10, dark);
      r(98, 90, 9, 10, dark);
      r(59, 65, 31, 11, dark);
      r(62, 67, 25, 7, GameTokens.unavailable);
      r(67, 62, 14, 5, GameTokens.gold);
    }
  }

  @override
  bool shouldRepaint(_StorePropPainter old) => old.location != location;
}

/// Original 24-pixel equipment marks, matching the coin and pack pixel scale.

class UpgradeMark extends StatelessWidget {
  const UpgradeMark({super.key, required this.automatic});
  final bool automatic;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 48,
    height: 48,
    child: ExcludeSemantics(
      child: CustomPaint(painter: _UpgradeMarkPainter(automatic)),
    ),
  );
}

class _UpgradeMarkPainter extends CustomPainter {
  const _UpgradeMarkPainter(this.automatic);
  final bool automatic;
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 24, s.height / 24);
    final p = Paint()..isAntiAlias = false;
    void r(double x, double y, double w, double h, Color col) {
      p.color = col;
      c.drawRect(Rect.fromLTWH(x, y, w, h), p);
    }

    r(1, 3, 22, 19, GameTokens.outline);
    r(3, 5, 18, 14, GameTokens.matInset);
    r(3, 5, 18, 2, GameTokens.unavailable);
    if (automatic) {
      for (final x in [3.0, 18.0]) {
        r(x, 9, 3, 7, GameTokens.gold);
      }
      r(7, 3, 10, 19, GameTokens.gold);
      r(4, 7, 16, 12, GameTokens.gold);
      r(8, 7, 8, 11, GameTokens.woodDark);
      r(10, 9, 4, 7, GameTokens.paper);
      r(11, 10, 2, 4, GameTokens.gold);
    } else {
      r(11, 3, 3, 12, GameTokens.outline);
      r(10, 4, 3, 12, GameTokens.paper);
      r(5, 11, 13, 8, GameTokens.paper);
      r(7, 19, 10, 3, GameTokens.woodLight);
      r(4, 10, 3, 5, GameTokens.outline);
      r(5, 12, 2, 3, GameTokens.gold);
      r(14, 10, 3, 3, GameTokens.gold);
    }
  }

  @override
  bool shouldRepaint(_UpgradeMarkPainter old) => old.automatic != automatic;
}
