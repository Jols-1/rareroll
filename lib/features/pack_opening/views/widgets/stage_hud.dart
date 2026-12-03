import 'package:flutter/material.dart';

import '../../../../core/theme/game_tokens.dart';
import '../../view_models/pack_view_model.dart';
import 'visible_game_builder.dart';

/// A fixed HUD instrument; completion effects never alter the pack anchor.
class StageHud extends StatelessWidget {
  const StageHud({super.key, required this.viewModel});
  final PackViewModel viewModel;

  @override
  Widget build(BuildContext context) => VisibleGameBuilder(
    listenable: viewModel,
    builder: (context) {
      final vm = viewModel;
      final milestone = vm.nextMilestone;
      return Semantics(
        label:
            'Stage ${vm.stage}, ${vm.stageProgress} of ${vm.stageRequired} packs completed. ${milestone == null ? 'All configured milestones completed.' : 'Next milestone: complete Stage $milestone.'}',
        child: ExcludeSemantics(
          child: Container(
            key: const ValueKey('stage-hud'),
            color: GameTokens.hud,
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 7),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: MediaQuery.textScalerOf(context).scale(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Stage ${vm.stage}',
                            style: const TextStyle(
                              color: GameTokens.gold,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            '${vm.stageProgress} / ${vm.stageRequired} packs',
                            style: const TextStyle(
                              color: GameTokens.paper,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  milestone == null
                      ? 'Milestones complete · keep collecting'
                      : 'Milestone $milestone',
                  maxLines: 1,
                  style: const TextStyle(color: GameTokens.quiet, fontSize: 11),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 3,
                  width: double.infinity,
                  child: ColoredBox(
                    color: GameTokens.outline,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: vm.stageProgress / vm.stageRequired,
                        child: const ColoredBox(color: GameTokens.gold),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
