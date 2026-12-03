import 'package:flutter/material.dart';

import '../../../../core/theme/game_tokens.dart';
import '../../models/pack_game.dart';
import '../../view_models/pack_view_model.dart';
import 'game_panel.dart';
import 'game_surface.dart';
import 'store_fixture.dart';

class AutomationControls extends StatelessWidget {
  const AutomationControls({super.key, required this.viewModel});
  final PackViewModel viewModel;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      StoreFixture(
        workshop: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _heading(
              context,
              'Auto-Sell',
              viewModel.autoSellUnlocked,
              const GameCoinMark(),
            ),
            const SizedBox(height: 8),
            const Text(
              'Sell only new ordinary rewards. Keep existing cards, discoveries and Special Cards.',
              style: TextStyle(color: GameTokens.quiet, fontSize: 12),
            ),
            const SizedBox(height: 12),
            GamePurchaseButton(
              buttonKey: const ValueKey('unlock-auto-sell'),
              price: viewModel.autoSellUnlocked ? null : PackGame.autoSellCost,
              label: viewModel.autoSellUnlocked ? 'Purchased' : 'Unlock',
              onPressed: viewModel.canUnlockAutoSell
                  ? viewModel.unlockAutoSell
                  : null,
            ),
            const SizedBox(height: 6),
            _purchaseHint(
              context,
              PackGame.autoSellCost,
              viewModel.canUnlockAutoSell,
              viewModel.autoSellUnlocked,
            ),
            const SizedBox(height: 10),
            _toggle(
              'auto-sell-toggle',
              'Auto-Sell new cards',
              viewModel.autoSellEnabled,
              viewModel.autoSellUnlocked,
              viewModel.autoSellEnabled
                  ? 'On · discoveries still count'
                  : 'Off · keep new cards',
              () => viewModel.setAutoSellEnabled(!viewModel.autoSellEnabled),
            ),
          ],
        ),
      ),
      const Padding(
        padding: EdgeInsets.fromLTRB(4, 12, 4, 0),
        child: Text(
          'Idle play runs while this game is open and visible. Auto-Tapper opens free spawning packs. Auto-Sell is optional.',
          style: TextStyle(color: GameTokens.quiet, fontSize: 12),
        ),
      ),
    ],
  );
  Widget _heading(
    BuildContext context,
    String name,
    bool unlocked,
    Widget icon,
  ) => Row(
    children: [
      SizedBox(width: 38, height: 38, child: Center(child: icon)),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: GameTokens.action.copyWith(
                fontSize: 21,
                color: GameTokens.paper,
              ),
            ),
            SizedBox(
              height: MediaQuery.textScalerOf(context).scale(10) > 14 ? 48 : 24,
              child: Text(
                unlocked ? 'MODULE UNLOCKED' : 'LOCKED · ONE-TIME PURCHASE',
                maxLines: 2,
                style: TextStyle(
                  color: unlocked ? GameTokens.purchase : GameTokens.quiet,
                  fontSize: 10,
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
  Widget _toggle(
    String id,
    String title,
    bool value,
    bool unlocked,
    String status,
    VoidCallback toggle,
  ) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(color: GameTokens.paper, fontSize: 12),
            ),
            const SizedBox(height: 3),
            Text(
              status,
              style: const TextStyle(color: GameTokens.quiet, fontSize: 11),
            ),
          ],
        ),
      ),
      const SizedBox(width: 10),
      Semantics(
        toggled: value,
        label: title,
        child: SizedBox(
          width: 84,
          height: 48,
          child: GameButton(
            buttonKey: ValueKey(id),
            color: value ? GameTokens.purchase : GameTokens.information,
            onPressed: unlocked && !viewModel.isLoading ? toggle : null,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                !unlocked
                    ? 'LOCKED'
                    : value
                    ? 'ON'
                    : 'OFF',
              ),
            ),
          ),
        ),
      ),
    ],
  );
  Widget _purchaseHint(
    BuildContext context,
    int price,
    bool canBuy,
    bool unlocked,
  ) => SizedBox(
    height: MediaQuery.textScalerOf(context).scale(11) > 16 ? 96 : 32,
    child: Text(
      unlocked
          ? 'Unlocked. Choose when to switch on.'
          : viewModel.coins < price
          ? 'Need ${price - viewModel.coins} more coins.'
          : !canBuy
          ? 'Keep funds or sellable cards for a Beginner Pack.'
          : 'One-time unlock. Starts switched off.',
      style: const TextStyle(color: GameTokens.quiet, fontSize: 11),
    ),
  );
}
