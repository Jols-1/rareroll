import 'package:flutter/material.dart';

import '../../../core/theme/rare_roll_theme.dart';
import '../models/helper_definition.dart';
import '../view_models/pack_view_model.dart';

class HelpersScreen extends StatelessWidget {
  const HelpersScreen({
    super.key,
    required this.viewModel,
    this.embedded = false,
  });
  final PackViewModel viewModel;
  final bool embedded;

  static const _icons = <String, IconData>{
    'swift_hand': Icons.back_hand,
    'clockwork_owl': Icons.schedule,
    'golden_dealer': Icons.paid,
    'pack_whisperer': Icons.auto_awesome,
  };

  @override
  Widget build(BuildContext context) {
    final body = SafeArea(
      top: !embedded,
      child: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          final helpers = viewModel.helpers;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('HELPER CARDS', style: RareRollTheme.heading),
                    const SizedBox(height: 8),
                    const Text(
                      'Rare bonus drops from eligible packs. Each helper grants a persistent buff that stacks with coin upgrades.',
                      style: TextStyle(color: RareRollColors.muted),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Beginner: 0% • Basic: 0.2% • Advanced: 0.5% • Premium: 1% • Legendary: 2%',
                      style: TextStyle(color: RareRollColors.muted, fontSize: 12),
                    ),
                    const SizedBox(height: 24),
                    for (final def in HelperDefinition.all) ...[
                      _helperTile(def, helpers),
                      const SizedBox(height: 16),
                    ],
                    const Divider(height: 32),
                    const Text(
                      'Active bonuses',
                      style: RareRollTheme.heading,
                    ),
                    const SizedBox(height: 12),
                    Text('Manual tap bonus: +${(helpers.manualTapBonus * 100).round()}%'),
                    Text('Auto-tapper speed bonus: +${(helpers.autoSpeedBonus * 100).round()}%'),
                    Text('Sale price bonus: +${(helpers.saleBonus * 100).round()}%'),
                    Text('Progress reduction: -${(helpers.progressReduction * 100).round()}%'),
                    const SizedBox(height: 24),
                    const Text(
                      'Helpers cannot be sold. Duplicate drops upgrade the same helper.',
                      style: TextStyle(color: RareRollColors.muted),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    if (embedded) return body;

    return Scaffold(
      appBar: AppBar(
        title: const Text('HELPERS', style: RareRollTheme.heading),
      ),
      body: body,
    );
  }

  Widget _helperTile(HelperDefinition def, HelperInventory helpers) {
    final level = helpers.level(def.id);
    final owned = level > 0;
    final maxed = helpers.isMaxed(def.id);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: RareRollColors.panel,
        border: Border.all(
          color: owned ? RareRollColors.gold : RareRollColors.slate,
          width: owned ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            _icons[def.id] ?? Icons.help_outline,
            size: 36,
            color: owned ? RareRollColors.gold : RareRollColors.slate,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  def.name,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: owned ? RareRollColors.cream : RareRollColors.muted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  def.description,
                  style: const TextStyle(color: RareRollColors.muted),
                ),
                const SizedBox(height: 4),
                Text(
                  owned
                      ? maxed
                          ? 'Level $level / ${HelperInventory.maxLevel} (MAX)'
                          : 'Level $level / ${HelperInventory.maxLevel}'
                      : 'Not yet found',
                  style: TextStyle(
                    color: owned ? RareRollColors.mint : RareRollColors.slate,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
