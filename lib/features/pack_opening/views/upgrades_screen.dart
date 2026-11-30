import 'package:flutter/material.dart';

import '../../../core/theme/rare_roll_theme.dart';
import '../view_models/pack_view_model.dart';

class UpgradesScreen extends StatelessWidget {
  const UpgradesScreen({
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
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${viewModel.coins} coins',
                    style: RareRollTheme.heading,
                  ),

                  // ── Tap Strength ──
                  const SizedBox(height: 24),
                  const Text('Tap Strength', style: RareRollTheme.heading),
                  const SizedBox(height: 12),
                  Text('Level ${viewModel.tapStrengthLevel} / 10'),
                  Text('${viewModel.tapStrength} progress per manual tap'),
                  const SizedBox(height: 16),
                  if (!viewModel.tapUpgradeMaxed)
                    Text(
                      'Next level: ${viewModel.tapStrength + 1} progress per tap. Applies immediately, including your active pack.',
                    ),
                  const SizedBox(height: 16),
                  FilledButton(
                    key: const ValueKey('buy-tap-upgrade'),
                    onPressed: viewModel.canUpgradeTap
                        ? viewModel.buyTapUpgrade
                        : null,
                    child: Text(
                      viewModel.tapUpgradeMaxed
                          ? 'Maximum level'
                          : 'Upgrade • ${viewModel.tapUpgradeCost} coins',
                    ),
                  ),
                  if (!viewModel.tapUpgradeMaxed &&
                      viewModel.coins < viewModel.tapUpgradeCost)
                    Text(
                      'Need ${viewModel.tapUpgradeCost - viewModel.coins} more coins.',
                    ),
                  if (!viewModel.tapUpgradeMaxed &&
                      viewModel.coins >= viewModel.tapUpgradeCost &&
                      viewModel.upgradeWouldStrandPlayer)
                    const Text(
                      'Keep enough coins or sellable cards for a Beginner Pack before upgrading.',
                    ),
                  const SizedBox(height: 8),
                  const Text(
                    'Each level adds 1 progress per tap. Prices start at 30 coins and double each level.',
                  ),

                  // ── Auto-Tapper ──
                  const Divider(height: 40),
                  const Text('Auto-Tapper', style: RareRollTheme.heading),
                  const SizedBox(height: 12),
                  Text(
                    'Level ${viewModel.autoTapperLevel} / 10',
                  ),
                  if (viewModel.autoTapperLevel > 0)
                    Text(
                      '${viewModel.autoProgressPerSecond.toStringAsFixed(1)} progress / sec',
                      style: TextStyle(color: RareRollColors.mint),
                    )
                  else
                    const Text(
                      'Not yet purchased',
                      style: TextStyle(color: RareRollColors.muted),
                    ),
                  const SizedBox(height: 16),
                  if (!viewModel.autoTapperMaxed)
                    Text(
                      viewModel.autoTapperLevel == 0
                          ? 'Buy to automatically add progress to your active pack.'
                          : 'Next level: ${((viewModel.autoTapperLevel + 1) * 0.5).toStringAsFixed(1)} progress / sec.',
                    ),
                  const SizedBox(height: 16),
                  FilledButton(
                    key: const ValueKey('buy-auto-tapper'),
                    onPressed: viewModel.canBuyAutoTapper
                        ? viewModel.buyAutoTapper
                        : null,
                    child: Text(
                      viewModel.autoTapperMaxed
                          ? 'Maximum level'
                          : 'Buy Auto-Tapper • ${viewModel.autoTapperCost} coins',
                    ),
                  ),
                  if (!viewModel.autoTapperMaxed &&
                      viewModel.coins < viewModel.autoTapperCost)
                    Text(
                      'Need ${viewModel.autoTapperCost - viewModel.coins} more coins.',
                    ),
                  const SizedBox(height: 8),
                  const Text(
                    'Adds opening progress automatically while a paid pack is active. +0.5 progress/sec per level. Prices start at 200 coins and double each level.',
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Auto-tappers pause when you have no active pack. They do not buy packs for you.',
                    style: TextStyle(color: RareRollColors.muted),
                  ),

                  const SizedBox(height: 24),
                  const Text(
                    'All upgrades persist across sessions.',
                    style: TextStyle(color: RareRollColors.muted),
                  ),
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
        title: const Text('UPGRADES', style: RareRollTheme.heading),
      ),
      body: body,
    );
  }
}
