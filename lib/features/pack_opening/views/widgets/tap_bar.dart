import 'package:flutter/material.dart';

import '../../../../core/theme/game_tokens.dart';
import '../../view_models/pack_view_model.dart';
import 'game_panel.dart';

/// Optional thumb/accessibility action; the pack is the primary touch target.
class TapBar extends StatelessWidget {
  const TapBar({super.key, required this.viewModel});
  final PackViewModel viewModel;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: viewModel,
    builder: (context, _) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: _stat('+${viewModel.tapStrength}', 'progress / tap'),
                ),
                Container(
                  width: 2,
                  height: 22,
                  color: GameTokens.quiet.withValues(alpha: .25),
                ),
                Expanded(
                  child: _stat(
                    viewModel.autoProgressPerSecond.toStringAsFixed(1),
                    'auto progress / sec',
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 50,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: GameButton(
                buttonKey: const ValueKey('tap-bar'),
                pressSound: false,
                color: GameTokens.paper,
                onPressed: viewModel.canTap ? viewModel.tapPack : null,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(viewModel.canTap ? 'TAP TO OPEN' : 'OPENING...'),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _stat(String value, String label) => Semantics(
    label: '$value $label',
    excludeSemantics: true,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: GameTokens.counter.copyWith(
              fontSize: 17,
              color: GameTokens.paper,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            style: const TextStyle(fontSize: 11, color: GameTokens.quiet),
          ),
        ],
      ),
    ),
  );
}
