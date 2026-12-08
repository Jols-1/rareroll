import 'package:flutter/material.dart';

import '../../../core/theme/game_tokens.dart';
import '../services/game_audio.dart';
import '../view_models/pack_view_model.dart';
import 'widgets/game_audio_scope.dart';
import 'widgets/game_modal.dart';
import 'widgets/game_panel.dart';
import 'widgets/game_scene.dart';

class RebirthScreen extends StatefulWidget {
  const RebirthScreen({super.key, required this.viewModel});
  final PackViewModel viewModel;
  @override
  State<RebirthScreen> createState() => _RebirthScreenState();
}

class _RebirthScreenState extends State<RebirthScreen> {
  bool _confirming = false;
  String? _result;
  static String percent(double n) => '${(n * 100).toStringAsFixed(1)}%';
  Future<void> _confirm() async {
    final vm = widget.viewModel;
    if (_confirming || !vm.canRebirth) return;
    final count = vm.rebirthProgress.count;
    setState(() => _confirming = true);
    final accepted = await showGameDialog<bool>(
      context: context,
      builder: (ctx) => GameDialog(
        title: 'Begin rebirth ${count + 1}?',
        content: const Text(
          'Your current run will reset. Owned Special Cards stay, at Level 1. Lifetime discoveries, statistics, permanent bonuses and preferences remain. This cannot be undone.',
        ),
        actions: [
          GameButton(
            onPressed: () => dismissGameModal(ctx, false),
            child: const Text('Keep this run'),
          ),
          GameButton(
            buttonKey: const ValueKey('confirm-rebirth'),
            onPressed: () => dismissGameModal(ctx, true),
            child: const Text('Confirm rebirth'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (accepted == true) {
      final success = await vm.rebirth(expectedCount: count);
      if (!mounted) return;
      if (success) GameAudioScope.of(context)?.play(GameSound.special);
      _result = success
          ? 'Rebirth saved. Your new free pack is ready.'
          : vm.saveStatus ?? 'Requirements changed. Your run was kept.';
    }
    setState(() => _confirming = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: GameScene(
      location: GameLocation.helpers,
      child: SafeArea(
        child: ListenableBuilder(
          listenable: widget.viewModel,
          builder: (context, _) {
            final vm = widget.viewModel;
            final current = vm.rebirthProgress,
                next = current.earn(vm.prestigeRules);
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      tooltip: 'Back to game',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.arrow_back,
                        color: GameTokens.paper,
                      ),
                    ),
                  ),
                  const Text('A NEW BEGINNING', style: GameTokens.eyebrow),
                  const SizedBox(height: 8),
                  Text(
                    'Rebirth ${current.count}',
                    style: GameTokens.action.copyWith(
                      fontSize: 32,
                      color: GameTokens.paper,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Stage ${vm.stage} / ${vm.rebirthRequirement} required',
                    key: const ValueKey('rebirth-requirement'),
                    style: const TextStyle(
                      color: GameTokens.gold,
                      fontSize: 20,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Leave this run behind. Keep a stronger beginning.',
                    style: TextStyle(color: GameTokens.paper),
                  ),
                  const SizedBox(height: 24),
                  _section(
                    'Permanent bonuses',
                    '+${percent(current.coins)} coin income\n+${percent(current.taps)} manual tap power\n+${percent(current.special)} acquisition chance (percentage points)',
                  ),
                  _section(
                    'After your next rebirth',
                    '+${percent(next.coins)} total coin income\n+${percent(next.taps)} total manual tap power\n+${percent(next.special)} total acquisition chance (percentage points)\nThe following rebirth requires Stage ${vm.prestigeRules.requiredStage(current.count + 1)}.',
                  ),
                  _section(
                    'This run resets',
                    'Coins return to ${vm.rebirthStartingCoins}. Stage and stage progress return to 1 / 0. Ordinary card inventory, all upgrade shops and purchases, Auto Tappers, Critical Coins upgrades, Auto-Sell unlock, legacy paid queue, current pack and reveal state reset. Owned Super Rare / Special Cards return to Level 1.',
                  ),
                  _section(
                    'Yours to keep',
                    'Permanent Special Card ownership, lifetime discoveries and pack-opening statistics, previous rebirths and earned bonuses, sound volumes, vibration and reduced-motion preferences. A valid free pack starts the new run.',
                  ),
                  const Text(
                    'Bonuses add across rebirths. Acquisition bonuses stop at the configured cap; final probability never exceeds 100%. Coin and tap amounts use the existing whole-number rounding.',
                    style: TextStyle(color: GameTokens.quiet, fontSize: 12),
                  ),
                  const SizedBox(height: 20),
                  GameButton(
                    buttonKey: const ValueKey('begin-rebirth'),
                    onPressed: vm.canRebirth && !_confirming ? _confirm : null,
                    child: Text(
                      vm.isLoading
                          ? 'Saving rebirth…'
                          : vm.canRebirth
                          ? 'Begin rebirth'
                          : 'Reach Stage ${vm.rebirthRequirement}',
                    ),
                  ),
                  if (_result != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        _result!,
                        style: const TextStyle(color: GameTokens.paper),
                      ),
                    ),
                  if (vm.saveBlocked)
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text(
                        'Saving is paused. Retry loading saved progress in Settings.',
                        style: TextStyle(color: GameTokens.gold),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
  Widget _section(String title, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: GameTokens.action.copyWith(color: GameTokens.gold)),
        const SizedBox(height: 6),
        Text(
          text,
          style: const TextStyle(color: GameTokens.paper, height: 1.45),
        ),
      ],
    ),
  );
}
