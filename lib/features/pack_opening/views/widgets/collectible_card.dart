import 'package:flutter/material.dart';

import '../../../../core/theme/rare_roll_theme.dart';
import '../../models/card_definition.dart';
import 'card_artwork.dart';

/// Original paper frame shared by reveals and the collection album.
class CollectibleCard extends StatelessWidget {
  const CollectibleCard({
    super.key,
    this.card,
    this.owned,
    this.onTap,
    this.showDescription = false,
    this.footer,
  });
  final CardDefinition? card;
  final int? owned;
  final VoidCallback? onTap;
  final bool showDescription;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    final found = card != null;
    final accent = found ? Color(card!.rarity.color) : RareRollColors.slate;
    final content = Ink(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: found ? RareRollColors.cream : RareRollColors.panel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: found ? accent : RareRollColors.slate,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .18),
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(
          color: found ? RareRollColors.ink : RareRollColors.muted,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  found ? Icons.diamond_outlined : Icons.lock_outline,
                  size: 14,
                  color: accent,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    found ? card!.rarityLabel : 'UNFOUND',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .8,
                    ),
                  ),
                ),
                if (owned != null)
                  Text(
                    '×$owned',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              height: showDescription ? 140 : 100,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: found
                    ? accent.withValues(alpha: .12)
                    : RareRollColors.ink,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: accent.withValues(alpha: .3)),
              ),
              child: found
                  ? CardArtwork(card: card!, size: showDescription ? 120 : 88)
                  : const Icon(
                      Icons.auto_awesome_outlined,
                      size: 40,
                      color: RareRollColors.slate,
                    ),
            ),
            const SizedBox(height: 12),
            Text(
              found ? card!.name : 'Undiscovered',
              maxLines: showDescription ? null : 2,
              overflow: showDescription ? null : TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
            ),
            if (showDescription && found) ...[
              const SizedBox(height: 6),
              Text(card!.description, style: const TextStyle(fontSize: 13)),
            ],
            const SizedBox(height: 10),
            Text(
              footer ??
                  (found
                      ? '${card!.saleValue} coins · base value'
                      : 'Waiting to be found'),
              style: TextStyle(
                fontSize: 12,
                color: found ? const Color(0xFF425349) : RareRollColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
    if (onTap == null) {
      return Material(color: Colors.transparent, child: content);
    }
    return Semantics(
      button: true,
      label: found ? 'View ${card!.name}' : 'Undiscovered card',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          hoverColor: RareRollColors.ink.withValues(alpha: .08),
          focusColor: RareRollColors.mint.withValues(alpha: .25),
          borderRadius: BorderRadius.circular(12),
          child: content,
        ),
      ),
    );
  }
}
