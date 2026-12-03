import 'package:flutter/material.dart';

import '../../../../core/theme/game_tokens.dart';

/// Static archive/vault fittings. No particles, filters or animation resources.
class ArchiveSurface extends StatelessWidget {
  const ArchiveSurface({super.key, required this.child, this.vault = false});
  final Widget child;
  final bool vault;
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _ArchivePainter(vault: vault),
    child: Padding(padding: const EdgeInsets.all(14), child: child),
  );
}

class ArchiveHeading extends StatelessWidget {
  const ArchiveHeading({super.key, this.vault = false});
  final bool vault;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 12, 4, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    vault ? '04 / THE VAULT' : '03 / THE ARCHIVE',
                    style: GameTokens.eyebrow.copyWith(
                      color: vault ? GameTokens.gold : const Color(0xFFB9B5F0),
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    vault ? 'Special Cards' : 'The card archive',
                    style: GameTokens.title,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ExcludeSemantics(
              child: SizedBox(
                width: 86,
                height: 86,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _ArchivePainter(vault: vault, prop: true),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Text(
          vault
              ? 'Rare finds. Permanent power.'
              : 'Every discovery has a place.',
          style: const TextStyle(color: GameTokens.quiet, fontSize: 12),
        ),
      ],
    ),
  );
}

class _ArchivePainter extends CustomPainter {
  const _ArchivePainter({required this.vault, this.prop = false});
  final bool vault, prop;
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..isAntiAlias = false;
    void r(double x, double y, double w, double h, Color color) {
      p.color = color;
      c.drawRect(Rect.fromLTWH(x, y, w, h), p);
    }

    if (prop) {
      c.scale(s.width / 86, s.height / 86);
      r(3, 7, 80, 70, GameTokens.outline);
      r(6, 10, 74, 62, vault ? GameTokens.woodDark : const Color(0xFF62506E));
      r(6, 10, 74, 3, vault ? GameTokens.gold : GameTokens.quiet);
      if (vault) {
        r(12, 17, 62, 49, GameTokens.hud);
        r(19, 21, 21, 37, GameTokens.gold);
        r(22, 24, 15, 31, GameTokens.matInset);
        r(26, 31, 7, 13, GameTokens.paper);
        r(26, 47, 7, 2, GameTokens.gold);
        r(50, 30, 15, 15, GameTokens.woodLight);
        r(55, 26, 5, 23, GameTokens.gold);
        r(46, 35, 23, 5, GameTokens.gold);
        r(55, 35, 5, 5, GameTokens.outline);
      } else {
        for (var i = 0; i < 5; i++) {
          final x = 12 + i * 12.0;
          r(
            x,
            19 + (i.isEven ? 0 : 5),
            9,
            33,
            i.isEven ? GameTokens.paper : GameTokens.information,
          );
          r(x + 2, 24 + (i.isEven ? 0 : 5), 5, 3, GameTokens.outline);
          r(x + 2, 44 + (i.isEven ? 0 : 5), 5, 3, GameTokens.wood);
        }
        r(9, 54, 68, 5, GameTokens.woodLight);
        r(14, 61, 25, 9, GameTokens.wood);
        r(45, 61, 25, 9, GameTokens.wood);
        r(23, 63, 7, 2, GameTokens.paper);
        r(54, 63, 7, 2, GameTokens.paper);
      }
      r(0, 76, 86, 5, GameTokens.woodLight);
      r(4, 81, 78, 3, GameTokens.outline);
      return;
    }
    r(0, 0, s.width, s.height, GameTokens.outline);
    r(
      3,
      3,
      s.width - 6,
      s.height - 6,
      vault ? GameTokens.woodDark : const Color(0xFF62506E),
    );
    r(
      6,
      6,
      s.width - 12,
      s.height - 12,
      vault ? const Color(0xFF303339) : const Color(0xFF393443),
    );
    r(3, 3, s.width - 6, 3, vault ? GameTokens.gold : const Color(0xFF8A7794));
    r(
      3,
      s.height - 7,
      s.width - 6,
      4,
      vault ? GameTokens.woodLight : GameTokens.outline,
    );
    for (final x in [7.0, s.width - 10]) {
      r(x, 8, 3, 3, vault ? GameTokens.gold : GameTokens.quiet);
      r(x, s.height - 11, 3, 3, GameTokens.outline);
    }
  }

  @override
  bool shouldRepaint(_ArchivePainter old) =>
      old.vault != vault || old.prop != prop;
}

/// Original non-character sigils inside a metallic Special Card frame.
class SpecialCardArtwork extends StatelessWidget {
  const SpecialCardArtwork({super.key, required this.id, required this.owned});
  final String id;
  final bool owned;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        painter: _SpecialPainter(id, owned),
        size: const Size(80, 118),
      ),
    ),
  );
}

class _SpecialPainter extends CustomPainter {
  const _SpecialPainter(this.id, this.owned);
  final String id;
  final bool owned;
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 40, s.height / 59);
    final p = Paint()..isAntiAlias = false;
    void r(double x, double y, double w, double h, Color color) {
      p.color = color;
      c.drawRect(Rect.fromLTWH(x, y, w, h), p);
    }

    final metal = owned ? GameTokens.gold : GameTokens.unavailable;
    r(0, 2, 40, 57, GameTokens.outline);
    r(2, 0, 36, 56, metal);
    r(4, 2, 32, 52, GameTokens.woodLight);
    r(5, 3, 30, 50, GameTokens.matInset);
    r(7, 5, 26, 2, metal);
    r(7, 48, 26, 3, metal);
    for (final x in [4.0, 33.0]) {
      r(x, 2, 3, 3, GameTokens.paper);
      r(x, 51, 3, 3, metal);
    }
    if (!owned) {
      r(15, 17, 12, 4, metal);
      r(23, 21, 4, 7, metal);
      r(18, 27, 7, 4, metal);
      r(18, 30, 4, 5, metal);
      r(18, 39, 4, 4, metal);
    } else {
      switch (id) {
        case 'swift_hand':
          r(18, 13, 7, 12, metal);
          r(13, 24, 11, 4, metal);
          r(17, 28, 7, 5, metal);
          r(14, 33, 7, 8, metal);
          r(25, 15, 3, 8, GameTokens.paper);
        case 'clockwork_owl':
          r(12, 15, 16, 4, metal);
          r(8, 19, 4, 16, metal);
          r(28, 19, 4, 16, metal);
          r(12, 35, 16, 4, metal);
          r(18, 20, 3, 10, GameTokens.paper);
          r(21, 27, 6, 3, GameTokens.paper);
        case 'golden_dealer':
          r(12, 18, 16, 19, metal);
          r(9, 21, 22, 13, metal);
          r(17, 21, 6, 3, GameTokens.woodDark);
          r(15, 24, 4, 8, GameTokens.woodDark);
          r(17, 31, 6, 3, GameTokens.woodDark);
        case 'pack_whisperer':
          r(10, 16, 20, 24, metal);
          r(13, 20, 14, 16, GameTokens.woodDark);
          r(16, 24, 8, 8, GameTokens.paper);
          r(8, 12, 3, 3, GameTokens.paper);
          r(29, 40, 3, 3, GameTokens.paper);
      }
    }
    r(14, 44, 12, 1, metal);
  }

  @override
  bool shouldRepaint(_SpecialPainter old) => old.id != id || old.owned != owned;
}
