import 'package:flutter/material.dart';

import '../../../../core/theme/rare_roll_theme.dart';
import '../../view_models/pack_view_model.dart';

/// Quick sales alongside the latest pack rewards.
class CardSales extends StatelessWidget {
  const CardSales({super.key, required this.viewModel});
  final PackViewModel viewModel;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: RareRollColors.panel,
      border: Border.all(color: RareRollColors.slate),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('YOUR CARDS', style: RareRollTheme.heading),
        const SizedBox(height: 8),
        if (viewModel.ownedCards.isEmpty)
          const Text(
            'No unsold cards. Open a pack to find your next one.',
            style: TextStyle(color: RareRollColors.muted),
          ),
        for (final card in viewModel.ownedCards) ...[
          const SizedBox(height: 12),
          Text('${card.name} × ${viewModel.ownedCount(card.id)}'),
          const SizedBox(height: 6),
          OutlinedButton(
            key: ValueKey('sell-${card.id}'),
            onPressed: () => viewModel.sellOne(card.id),
            child: Text(
              'Sell one • +${viewModel.cardSaleValue(card)} coins',
              textAlign: TextAlign.center,
            ),
          ),
        ],
        const SizedBox(height: 12),
        FilledButton(
          key: const ValueKey('sell-all'),
          onPressed: viewModel.ownedCards.isEmpty ? null : viewModel.sellAll,
          child: Text(
            'Sell All • +${viewModel.saleTotal} coins',
            textAlign: TextAlign.center,
          ),
        ),
      ],
    ),
  );
}
