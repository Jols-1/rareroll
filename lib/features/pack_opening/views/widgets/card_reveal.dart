import 'package:flutter/material.dart';

import '../../../../core/theme/rare_roll_theme.dart';
import '../../../../core/theme/game_motion.dart';
import '../../models/card_definition.dart';
import 'collectible_card.dart';
import 'game_panel.dart';

class CardReveal extends StatelessWidget {
  const CardReveal({
    super.key,
    required this.card,
    required this.packNumber,
    this.rewards = const [],
    this.autoSaleCoins = 0,
    this.reducedMotion = false,
  });
  final CardDefinition? card;
  final int packNumber;
  final List<CardDefinition> rewards;
  final int autoSaleCoins;
  final bool reducedMotion;
  @override
  Widget build(BuildContext context) {
    final cards = rewards.isNotEmpty ? rewards : [?card];
    final content = Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (cards.isEmpty)
            const Text(
              'Your first find will appear here.',
              style: TextStyle(color: RareRollColors.muted),
            )
          else ...[
            Text(
              'Pack $packNumber opened — ${cards.length} card${cards.length == 1 ? '' : 's'}',
              style: const TextStyle(color: RareRollColors.muted),
            ),
            const SizedBox(height: 12),
            if (autoSaleCoins > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: GameBadge(
                  'Auto-sold new cards • +$autoSaleCoins coins',
                  key: const ValueKey('auto-sale-result'),
                  color: RareRollColors.gold,
                  icon: Icons.paid_outlined,
                ),
              ),
            LayoutBuilder(
              builder: (context, constraints) {
                final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
                final columns =
                    (constraints.maxWidth / (scale > 1.3 ? 260 : 180))
                        .floor()
                        .clamp(1, 3);
                final width =
                    (constraints.maxWidth - (columns - 1) * 12) / columns;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final reward in cards)
                      SizedBox(
                        width: width,
                        child: CollectibleCard(
                          card: reward,
                          showDescription: cards.length == 1,
                          footer: autoSaleCoins > 0
                              ? 'Auto-sold • discovery kept'
                              : 'Sale value: ${reward.saleValue} coins',
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
    if (cards.isEmpty ||
        reducedMotion ||
        MediaQuery.disableAnimationsOf(context)) {
      return content;
    }
    return TweenAnimationBuilder<double>(
      key: ValueKey('reveal-$packNumber'),
      tween: Tween(begin: 0, end: 1),
      duration: GameMotion.reveal,
      curve: Curves.easeOut,
      child: content,
      builder: (context, value, child) => Opacity(
        opacity: .5 + .5 * value,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - value)),
          child: Transform.scale(
            scale: .97 + .03 * value,
            alignment: Alignment.topCenter,
            child: child,
          ),
        ),
      ),
    );
  }
}
