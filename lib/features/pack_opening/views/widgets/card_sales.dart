import 'package:flutter/material.dart';

import '../../../../core/theme/rare_roll_theme.dart';
import '../../view_models/pack_view_model.dart';
import 'game_panel.dart';
import 'game_modal.dart';

class CardSales extends StatelessWidget {
  const CardSales({super.key, required this.viewModel});
  final PackViewModel viewModel;
  @override
  Widget build(BuildContext context) => GameModalPanel(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Your cards', style: RareRollTheme.heading),
          const SizedBox(height: 12),
          SizedBox(
            height: 52,
            child: GameButton(
              buttonKey: const ValueKey('sell-all'),
              onPressed: viewModel.ownedCards.isEmpty
                  ? null
                  : viewModel.sellAll,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Sell All • +${viewModel.saleTotal} coins',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          if (viewModel.ownedCards.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                'No unsold cards. Open a pack to find your next one.',
                style: TextStyle(color: RareRollColors.muted),
              ),
            ),
          for (final card in viewModel.ownedCards)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${card.name} × ${viewModel.ownedCount(card.id)}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  SizedBox(
                    height: 52,
                    child: GameButton(
                      buttonKey: ValueKey('sell-${card.id}'),
                      onPressed: () => viewModel.sellOne(card.id),
                      child: Text(
                        'Sell one • +${viewModel.cardSaleValue(card)} coins',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
