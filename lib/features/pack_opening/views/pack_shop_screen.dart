import 'package:flutter/material.dart';

import '../../../core/theme/rare_roll_theme.dart';
import '../models/pack_definition.dart';
import '../view_models/pack_view_model.dart';

class PackShopScreen extends StatelessWidget {
  const PackShopScreen({
    super.key,
    required this.viewModel,
    this.embedded = false,
  });
  final PackViewModel viewModel;

  /// When true the screen skips its own Scaffold/AppBar so it can be
  /// embedded inside a parent tab layout.
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final body = SafeArea(
      top: !embedded,
      child: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) => SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${viewModel.coins} coins',
                    key: const ValueKey('shop-coins'),
                    style: RareRollTheme.heading.copyWith(fontSize: 24),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Stock up here. Packs open in purchase order, one after another.',
                    style: TextStyle(color: RareRollColors.muted),
                  ),
                  const SizedBox(height: 20),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      '${viewModel.packTotal} packs in stack',
                      key: const ValueKey('shop-pack-total'),
                    ),
                  ),
                  if (viewModel.activePack != null)
                    Text(
                      'Current: ${viewModel.activePack!.name}. Your progress is kept.',
                    ),
                  if (!embedded &&
                      (viewModel.activePack != null ||
                          viewModel.storedPackTotal > 0)) ...[
                    FilledButton(
                      key: const ValueKey('return-to-pack'),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Go to packs'),
                    ),
                    const SizedBox(height: 16),
                  ],
                  // ── Quick sell section ──
                  if (viewModel.ownedCards.isNotEmpty) ...[
                    const Divider(height: 32),
                    const Text(
                      'QUICK SELL',
                      style: RareRollTheme.heading,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Sell cards fast to fund your next pack.',
                      style: TextStyle(color: RareRollColors.muted),
                    ),
                    const SizedBox(height: 12),
                    for (final card in viewModel.ownedCards)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${card.name} × ${viewModel.ownedCount(card.id)}',
                              ),
                            ),
                            OutlinedButton(
                              onPressed: () =>
                                  viewModel.sellOne(card.id),
                              child: Text(
                                'Sell • +${viewModel.cardSaleValue(card)}',
                              ),
                            ),
                          ],
                        ),
                      ),
                    FilledButton(
                      key: const ValueKey('shop-sell-all'),
                      onPressed: viewModel.ownedCards.isEmpty
                          ? null
                          : viewModel.sellAll,
                      child: Text(
                        'Sell All • +${viewModel.saleTotal} coins',
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  // ── Pack listings ──
                  for (final pack in viewModel.packs) _packTile(context, pack),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (embedded) return body;

    return Scaffold(
      appBar: AppBar(
        title: const Text('PACK SHOP', style: RareRollTheme.heading),
      ),
      body: body,
    );
  }

  Widget _packTile(BuildContext context, PackDefinition pack) {
    final missingCoins = (pack.price - viewModel.coins).clamp(0, pack.price);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: RareRollColors.panel,
        border: Border.all(
          color: pack.available ? RareRollColors.mint : RareRollColors.slate,
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            pack.name,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            '${pack.price} coins • ${pack.cardCountLabel} • ${pack.tapsRequired} taps',
          ),
          const SizedBox(height: 8),
          Text(
            'In stack: ${viewModel.packCount(pack.id)}',
            key: ValueKey('stored-${pack.id}'),
          ),
          const SizedBox(height: 8),
          Text(
            pack.rarityHint,
            style: const TextStyle(color: RareRollColors.muted),
          ),
          if (missingCoins > 0) ...[
            const SizedBox(height: 8),
            Text('Need $missingCoins more coins'),
          ],
          TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text('${pack.name} odds'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final rarity in viewModel.rarities)
                        Text('${rarity.name}: ${pack.odds[rarity.id] ?? 0}%'),
                      const SizedBox(height: 12),
                      const Text(
                        'Each card rolls separately. Cards within a rarity pool have equal chances.',
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ),
            child: const Text('View odds'),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: ValueKey('buy-${pack.id}'),
            onPressed: viewModel.canBuy(pack.id)
                ? () {
                    viewModel.buyPack(pack.id);
                  }
                : null,
            child: Text(
              'Buy • ${pack.price} coins',
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
