import 'package:flutter/material.dart';

import '../../../core/theme/game_tokens.dart';
import '../../../core/theme/rare_roll_theme.dart';
import '../models/helper_definition.dart';
import '../view_models/pack_view_model.dart';
import 'widgets/archive_fittings.dart';
import 'widgets/game_feedback.dart';
import 'widgets/game_scene.dart';
import 'widgets/visible_game_builder.dart';

/// Presentation of the existing permanent helper inventory. Legacy IDs/save
/// keys are deliberately unchanged; there is no second collectible system.
class SpecialCardsScreen extends StatelessWidget {
  const SpecialCardsScreen({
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
      child: CustomScrollView(
        key: const PageStorageKey('special-card-vault'),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const ArchiveHeading(vault: true),
                  VisibleGameBuilder(
                    listenable: vm,
                    select: () => HelperDefinition.all
                        .where((d) => vm.helpers.has(d.id))
                        .length,
                    builder: (context) => ArchiveSurface(
                      vault: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${HelperDefinition.all.where((d) => vm.helpers.has(d.id)).length} / ${HelperDefinition.all.length} permanently owned',
                            style: GameTokens.action.copyWith(
                              color: GameTokens.gold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Passive abilities stay active. These cards can never be sold.',
                            style: TextStyle(
                              color: GameTokens.quiet,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 13),
                  const Text(
                    'PROTECTED CARD DISPLAYS',
                    style: GameTokens.eyebrow,
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList.builder(
              itemCount: HelperDefinition.all.length,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _SpecialDisplay(
                  def: HelperDefinition.all[index],
                  vm: vm,
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'BONUS FINDS',
                    style: GameTokens.eyebrow.copyWith(color: GameTokens.gold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Special Cards arrive in addition to regular cards. Find another copy to raise its existing level, up to level 5. No coins are charged.',
                    style: TextStyle(color: GameTokens.quiet, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  for (final pack in vm.packs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              pack.name,
                              style: const TextStyle(
                                color: GameTokens.paper,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          Text(
                            '${GameNumbers.progressRate(vm.specialCardDropChance(pack.id) * 100)}%',
                            style: const TextStyle(
                              color: GameTokens.gold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 6),
                  const Text(
                    'Chance per pack opening. Special is a separate card category, not a rarity above Legendary.',
                    style: TextStyle(color: GameTokens.quiet, fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    if (embedded) return body;
    return Scaffold(
      appBar: AppBar(
        title: const Text('SPECIAL CARDS', style: RareRollTheme.heading),
      ),
      body: GameScene(location: GameLocation.helpers, child: body),
    );
  }
}

class _SpecialDisplay extends StatelessWidget {
  const _SpecialDisplay({required this.def, required this.vm});
  final HelperDefinition def;
  final PackViewModel vm;
  String _benefit(int level) {
    final percent = (def.effectAtLevel(level) * 100).round();
    return '${def.id == 'pack_whisperer' ? '-' : '+'}$percent%';
  }

  @override
  Widget build(BuildContext context) {
    return VisibleGameBuilder(
      listenable: vm,
      select: () => vm.helpers.level(def.id),
      builder: (context) {
        final level = vm.helpers.level(def.id),
            owned = level > 0,
            maxed = vm.helpers.isMaxed(def.id);
        return GameProgressFlash(
          progress: level,
          completion: 0,
          child: ArchiveSurface(
            key: ValueKey('special-${def.id}'),
            vault: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 78,
                      height: 116,
                      child: SpecialCardArtwork(id: def.id, owned: owned),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            owned ? 'PERMANENT' : 'NOT YET FOUND',
                            style: TextStyle(
                              color: owned ? GameTokens.gold : GameTokens.quiet,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            def.name,
                            style: GameTokens.title.copyWith(fontSize: 22),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            owned
                                ? 'Level $level / ${HelperInventory.maxLevel}${maxed ? ' \u00b7 MAX' : ''}'
                                : 'Rare bonus discovery',
                            style: const TextStyle(
                              color: GameTokens.quiet,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 9),
                          Text(
                            def.description,
                            style: const TextStyle(
                              color: GameTokens.paper,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (owned) ...[
                  Wrap(
                    spacing: 12,
                    runSpacing: 5,
                    children: [
                      Text(
                        'Now ${_benefit(level)}',
                        style: GameTokens.counter.copyWith(fontSize: 23),
                      ),
                      if (!maxed)
                        Text(
                          'Next ${_benefit(level + 1)}',
                          style: GameTokens.action.copyWith(
                            color: GameTokens.paper,
                            fontSize: 19,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Semantics(
                    label:
                        '${def.name} level $level of ${HelperInventory.maxLevel}',
                    child: Row(
                      children: [
                        for (var i = 0; i < HelperInventory.maxLevel; i++)
                          Expanded(
                            child: Container(
                              height: 7,
                              margin: const EdgeInsets.only(right: 3),
                              color: i < level
                                  ? GameTokens.gold
                                  : GameTokens.outline,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    maxed
                        ? 'Maximum level. Permanently active.'
                        : 'Find another copy to upgrade. No coin cost.',
                    style: const TextStyle(
                      color: GameTokens.quiet,
                      fontSize: 11,
                    ),
                  ),
                ] else
                  const Text(
                    'Find this rare bonus card to activate its permanent ability.',
                    style: TextStyle(color: GameTokens.quiet, fontSize: 11),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
