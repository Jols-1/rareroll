import 'package:flutter/material.dart';

import '../../../core/theme/game_tokens.dart';
import '../../../core/theme/rare_roll_theme.dart';
import '../view_models/pack_view_model.dart';
import 'widgets/automation_controls.dart';
import 'widgets/game_panel.dart';
import 'widgets/game_scene.dart';
import 'widgets/game_feedback.dart';
import 'widgets/store_fixture.dart';
import 'widgets/visible_game_builder.dart';

class UpgradesScreen extends StatelessWidget {
  const UpgradesScreen({
    super.key,
    required this.viewModel,
    this.embedded = false,
  });
  final PackViewModel viewModel;
  final bool embedded;
  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    final body = SafeArea(
      top: !embedded,
      child: VisibleGameBuilder(
        listenable: vm,
        builder: (context) => SingleChildScrollView(
          key: const PageStorageKey('equipment-workbench'),
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const StoreRoomHeading(
                location: GameLocation.workshop,
                title: 'The workshop',
                subtitle: 'A better tool. A faster opening.',
              ),
              _upgrade(
                context,
                automatic: false,
                title: 'Tap Strength',
                level: vm.tapStrengthLevel,
                maxLevel: vm.maxTapStrengthLevel,
                current: '${vm.tapStrength}',
                next: '${vm.nextTapStrength}',
                unit: 'progress / tap',
                keyName: 'buy-tap-upgrade',
                price: vm.tapUpgradeCost,
                maxed: vm.tapUpgradeMaxed,
                onBuy: vm.canUpgradeTap ? vm.buyTapUpgrade : null,
                hint: vm.tapUpgradeMaxed
                    ? 'Maximum level reached.'
                    : vm.coins < vm.tapUpgradeCost
                    ? 'Need ${vm.tapUpgradeCost - vm.coins} more coins.'
                    : vm.upgradeWouldStrandPlayer
                    ? 'Keep enough coins or sellable cards for a Beginner Pack.'
                    : 'Special Card bonuses included. Applies immediately.',
              ),
              const SizedBox(height: 12),
              _upgrade(
                context,
                automatic: true,
                title: 'Auto-Tapper',
                level: vm.autoTapperLevel,
                maxLevel: vm.maxAutoTapperLevel,
                current: GameNumbers.progressRate(vm.autoProgressPerSecond),
                next: GameNumbers.progressRate(vm.nextAutoProgressPerSecond),
                unit: 'progress / sec',
                keyName: 'buy-auto-tapper',
                price: vm.autoTapperCost,
                maxed: vm.autoTapperMaxed,
                onBuy: vm.canBuyAutoTapper ? vm.buyAutoTapper : null,
                hint: vm.autoTapperMaxed
                    ? 'Maximum level reached.'
                    : vm.coins < vm.autoTapperCost
                    ? 'Need ${vm.autoTapperCost - vm.coins} more coins.'
                    : !vm.canBuyAutoTapper
                    ? 'Keep enough coins or sellable cards for a Beginner Pack.'
                    : 'Opens each automatic pack. Special Card bonuses included.',
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 22, 4, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('AUTOMATION MODULES', style: GameTokens.eyebrow),
                    SizedBox(height: 5),
                    Text(
                      'Unlock once. Switch on when ready.',
                      style: TextStyle(color: GameTokens.quiet, fontSize: 12),
                    ),
                  ],
                ),
              ),
              AutomationControls(viewModel: vm),
              const SizedBox(height: 14),
              const Text(
                'Upgrades and settings stay with your saved progress.',
                style: TextStyle(color: GameTokens.quiet, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
    if (embedded) return body;
    return Scaffold(
      appBar: AppBar(
        title: const Text('UPGRADES', style: RareRollTheme.heading),
      ),
      body: GameScene(location: GameLocation.workshop, child: body),
    );
  }

  Widget _upgrade(
    BuildContext context, {
    required bool automatic,
    required String title,
    required int level,
    required int maxLevel,
    required String current,
    required String next,
    required String unit,
    required String keyName,
    required int price,
    required bool maxed,
    required VoidCallback? onBuy,
    required String hint,
  }) {
    final large = MediaQuery.textScalerOf(context).scale(12) > 18;
    final purchase = GamePurchaseButton(
      buttonKey: ValueKey(keyName),
      price: maxed ? null : price,
      label: maxed ? 'Maximum level' : 'Upgrade',
      onPressed: onBuy,
    );
    final benefit = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (large) ...[
          Text(
            'Now $current',
            style: GameTokens.counter.copyWith(
              fontSize: 24,
              color: GameTokens.paper,
            ),
          ),
          Text(
            maxed ? 'MAX' : 'Next $next',
            style: GameTokens.counter.copyWith(
              fontSize: 24,
              color: GameTokens.purchase,
            ),
          ),
        ] else
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              maxed ? current : '$current \u2192 $next',
              key: ValueKey('$keyName-benefit'),
              style: GameTokens.counter.copyWith(
                fontSize: 24,
                color: GameTokens.paper,
              ),
            ),
          ),
        Text(
          unit,
          style: const TextStyle(color: GameTokens.quiet, fontSize: 11),
        ),
      ],
    );
    return GameProgressFlash(
      progress: level,
      completion: 0,
      child: StoreFixture(
        key: ValueKey('upgrade-row-$keyName'),
        workshop: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                UpgradeMark(automatic: automatic),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GameTokens.action.copyWith(
                          fontSize: 21,
                          color: GameTokens.paper,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Level $level / $maxLevel',
                        style: const TextStyle(
                          color: GameTokens.quiet,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (large) ...[
              benefit,
              const SizedBox(height: 10),
              purchase,
            ] else
              Row(
                children: [
                  Expanded(child: benefit),
                  const SizedBox(width: 10),
                  SizedBox(width: 144, child: purchase),
                ],
              ),
            const SizedBox(height: 12),
            Semantics(
              label: '$title level progress',
              value: '$level of $maxLevel',
              child: SizedBox(
                height: 10,
                child: Row(
                  children: [
                    for (var i = 0; i < maxLevel; i++)
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.only(right: 3),
                          decoration: BoxDecoration(
                            color: i < level
                                ? GameTokens.gold
                                : GameTokens.outline,
                            border: Border(
                              top: BorderSide(
                                color: i < level
                                    ? GameTokens.paper
                                    : GameTokens.matInset,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: large ? 90 : 36,
              child: Text(
                hint,
                maxLines: large ? 3 : 2,
                style: const TextStyle(color: GameTokens.quiet, fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
