import 'package:flutter/material.dart';

import '../../../core/theme/game_tokens.dart';
import '../../../core/theme/rare_roll_theme.dart';
import '../view_models/pack_view_model.dart';
import '../models/upgrade_catalog.dart';
import '../models/upgrade_progress.dart';
import 'widgets/automation_controls.dart';
import 'widgets/game_panel.dart';
import 'widgets/game_scene.dart';
import 'widgets/game_feedback.dart';
import 'widgets/store_fixture.dart';
import 'widgets/visible_game_builder.dart';

class UpgradesScreen extends StatefulWidget {
  const UpgradesScreen({
    super.key,
    required this.viewModel,
    this.embedded = false,
  });
  final PackViewModel viewModel;
  final bool embedded;
  @override
  State<UpgradesScreen> createState() => _UpgradesScreenState();
}

class _UpgradesScreenState extends State<UpgradesScreen> {
  String? selectedShop;
  int quantity = 1;
  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final body = SafeArea(
      top: !widget.embedded,
      child: VisibleGameBuilder(
        listenable: vm,
        builder: (context) {
          final shops = vm.upgradeShops;
          final shop =
              shops.where((s) => s.id == selectedShop).firstOrNull ??
              shops.first;
          return SingleChildScrollView(
            key: const PageStorageKey('equipment-workbench'),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                StoreRoomHeading(
                  location: GameLocation.workshop,
                  title: shop.name,
                  subtitle:
                      '${vm.maxedUpgrades(shop)} / ${shop.upgrades.length} upgrades maxed. ${shop.requiredMaxed} needed (${shop.completionPercent}%).',
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final item in shops)
                      ChoiceChip(
                        showCheckmark: false,
                        selectedColor: GameTokens.gold,
                        backgroundColor: GameTokens.matInset,
                        labelStyle: GameTokens.action.copyWith(
                          fontSize: 14,
                          color: shop.id == item.id
                              ? GameTokens.outline
                              : GameTokens.paper,
                        ),
                        shape: const BeveledRectangleBorder(
                          borderRadius: BorderRadius.all(
                            Radius.circular(GameTokens.cut),
                          ),
                        ),
                        label: Text(item.name),
                        selected: shop.id == item.id,
                        onSelected: (_) =>
                            setState(() => selectedShop = item.id),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '${vm.tapStrength} tap power  |  ${GameNumbers.progressRate(vm.autoProgressPerSecond)} auto damage/sec',
                  style: const TextStyle(color: GameTokens.paper),
                ),
                const SizedBox(height: 8),
                Text(
                  'Critical Coins ${(vm.criticalCoinsChance * 100).toStringAsFixed(1)}% chance, +${(vm.criticalCoinsBonus * 100).toStringAsFixed(0)}% sale bonus. One roll per sale action, including Auto-Sell batches.',
                  style: const TextStyle(color: GameTokens.quiet, fontSize: 12),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final n in [1, 10, 100, 0])
                      ChoiceChip(
                        showCheckmark: false,
                        selectedColor: GameTokens.gold,
                        backgroundColor: GameTokens.matInset,
                        labelStyle: GameTokens.action.copyWith(
                          fontSize: 14,
                          color: quantity == n
                              ? GameTokens.outline
                              : GameTokens.paper,
                        ),
                        shape: const BeveledRectangleBorder(
                          borderRadius: BorderRadius.all(
                            Radius.circular(GameTokens.cut),
                          ),
                        ),
                        key: ValueKey('bulk-$n'),
                        label: Text(n == 0 ? 'MAX' : 'x$n'),
                        selected: quantity == n,
                        onSelected: (_) => setState(() => quantity = n),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                for (final definition in shop.upgrades) ...[
                  _offer(context, vm, definition),
                  const SizedBox(height: 12),
                ],
                if (vm.lockedUpgradeShops.isNotEmpty)
                  Text(
                    'Next: ${vm.lockedUpgradeShops.first.name}. Max ${shops.last.requiredMaxed} upgrades in ${shops.last.name}. Unlocked shops and their effects stay forever.',
                    style: const TextStyle(
                      color: GameTokens.quiet,
                      fontSize: 12,
                    ),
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
          );
        },
      ),
    );
    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(
        title: const Text('UPGRADES', style: RareRollTheme.heading),
      ),
      body: GameScene(location: GameLocation.workshop, child: body),
    );
  }

  Widget _offer(
    BuildContext context,
    PackViewModel vm,
    UpgradeDefinition definition,
  ) {
    final requestedQuantity = quantity;
    final UpgradeQuote quote = vm.upgradeQuote(
      definition.id,
      requestedQuantity,
    )!;
    final keyName = switch (definition.id) {
      'legacy_tap' => 'buy-tap-upgrade',
      'legacy_auto' => 'buy-auto-tapper',
      _ => 'buy-${definition.id}',
    };
    return _upgrade(
      context,
      automatic:
          definition.type == UpgradeEffect.autoTapper ||
          definition.type == UpgradeEffect.autoPercent,
      title: definition.name,
      level: quote.fromLevel,
      resultingLevel: quote.toLevel,
      maxLevel: definition.maxLevel,
      current: definition.effectLabel(quote.fromLevel),
      next: definition.effectLabel(quote.toLevel),
      unit: definition.description,
      keyName: keyName,
      price: quote.quantity == 0 && !quote.maxed
          ? definition.cost(quote.fromLevel)
          : quote.cost,
      buyLabel: quote.quantity == 0
          ? 'Need coins'
          : quantity == 1
          ? 'Upgrade'
          : 'Buy ${quote.quantity}',
      maxed: quote.maxed,
      onBuy: !vm.isLoading && quote.affordable
          ? () => vm.buyUpgrade(
              definition.id,
              requestedQuantity,
              expectedLevel: quote.fromLevel,
            )
          : null,
      hint: quote.maxed
          ? 'Maximum level reached.'
          : quote.affordable
          ? 'Buy ${quote.quantity} ${quote.quantity == 1 ? 'level' : 'levels'}. This unlocked offer is permanently preserved.'
          : 'Need ${quote.cost > vm.coins ? quote.cost - vm.coins : definition.cost(quote.fromLevel) - vm.coins} more coins.',
    );
  }

  Widget _upgrade(
    BuildContext context, {
    required bool automatic,
    required String title,
    required int level,
    required int maxLevel,
    required int resultingLevel,
    required String current,
    required String next,
    required String unit,
    required String keyName,
    required int price,
    required String buyLabel,
    required bool maxed,
    required VoidCallback? onBuy,
    required String hint,
  }) {
    final large = MediaQuery.textScalerOf(context).scale(12) > 18;
    final purchase = SizedBox(
      height: 56,
      child: GamePurchaseButton(
        buttonKey: ValueKey(keyName),
        price: maxed ? null : price,
        label: maxed ? 'Maximum level' : buyLabel,
        onPressed: onBuy,
      ),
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
                        'Level $level -> $resultingLevel / $maxLevel',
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
                child: LayoutBuilder(
                  builder: (context, constraints) => Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: constraints.maxWidth * level / maxLevel,
                      color: GameTokens.gold,
                    ),
                  ),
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
