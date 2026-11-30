import 'package:flutter/material.dart';

import '../../../../core/theme/rare_roll_theme.dart';
import '../../view_models/pack_view_model.dart';
import 'progress_meter.dart';

/// Keeps the primary action reachable while rewards and sales scroll above it.
class TapBar extends StatelessWidget {
  const TapBar({super.key, required this.viewModel});
  final PackViewModel viewModel;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: viewModel,
    builder: (context, _) => DecoratedBox(
      decoration: const BoxDecoration(
        color: RareRollColors.panel,
        border: Border(top: BorderSide(color: RareRollColors.slate)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(24, 12, 24, 16),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (viewModel.activePack != null) ...[
                  ProgressMeter(
                    progress: viewModel.progress,
                    requiredTaps: viewModel.tapsRequired,
                    fraction: viewModel.progressFraction,
                    remaining: viewModel.tapsRemaining,
                  ),
                  const SizedBox(height: 12),
                ],
                FilledButton(
                  key: const ValueKey('tap-bar'),
                  onPressed: viewModel.canTap ? viewModel.tapPack : null,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 64),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        viewModel.canTap ? 'TAP' : 'NO PACKS LEFT',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (viewModel.canTap)
                        Text(
                          '+${viewModel.tapStrength} progress',
                          style: const TextStyle(
                            fontSize: 12,
                            letterSpacing: 0,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
