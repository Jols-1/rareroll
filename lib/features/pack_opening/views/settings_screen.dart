import 'package:flutter/material.dart';

import '../../../core/theme/game_tokens.dart';
import '../view_models/pack_view_model.dart';
import 'widgets/game_modal.dart';
import 'widgets/game_panel.dart';
import 'widgets/title_scene.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.viewModel});
  final PackViewModel viewModel;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: TitleScene(
      showLamp: false,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 0),
              child: Row(
                children: [
                  BackButton(
                    onPressed: () => Navigator.pop(context),
                    color: GameTokens.paper,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('Settings', style: GameTokens.title),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: viewModel,
                builder: (context, _) => SingleChildScrollView(
                  key: const PageStorageKey('settings-scroll'),
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _section('YOUR DESK, YOUR PACE', [
                        const Text(
                          'Comfort and feedback',
                          style: GameTokens.title,
                        ),
                        const SizedBox(height: 12),
                        _toggle(
                          'reduced-motion-toggle',
                          'Reduce motion',
                          viewModel.reducedMotion,
                          viewModel.setReducedMotion,
                        ),
                        const SizedBox(height: 7),
                        const Text(
                          'Skip movement without changing cards, progress or rewards. Device motion preferences are always respected.',
                          style: TextStyle(
                            color: GameTokens.quiet,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _toggle(
                          'vibration-toggle',
                          'Vibration',
                          viewModel.vibrationEnabled,
                          viewModel.setVibrationEnabled,
                        ),
                        const SizedBox(height: 7),
                        const Text(
                          'Light feedback for manual taps and transactions on supported mobile devices.',
                          style: TextStyle(
                            color: GameTokens.quiet,
                            fontSize: 12,
                          ),
                        ),
                      ]),
                      const SizedBox(height: 16),
                      _section('AUDIO', [
                        _volume(
                          'Music volume',
                          viewModel.musicVolume,
                          viewModel.setMusicVolume,
                        ),
                        _volume(
                          'Sound effects volume',
                          viewModel.effectsVolume,
                          viewModel.setEffectsVolume,
                        ),
                      ]),
                      const SizedBox(height: 16),
                      _section('SAVED PROGRESS', [
                        Text(
                          viewModel.isSaving
                              ? 'Saving...'
                              : viewModel.saveStatus ??
                                    'Progress saves automatically',
                          style: GameTokens.action.copyWith(
                            color: GameTokens.paper,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (viewModel.saveBlocked) ...[
                          _button(
                            'Retry loading saved progress',
                            viewModel.isLoading ? null : viewModel.loadSave,
                          ),
                          const SizedBox(height: 10),
                        ],
                        _button(
                          'Save now',
                          viewModel.isLoading ||
                                  viewModel.isSaving ||
                                  viewModel.saveBlocked
                              ? null
                              : viewModel.forceSave,
                          key: const ValueKey('save-now'),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Progress stays on this device. Idle play runs while the game is open; there are no offline earnings.',
                          style: TextStyle(
                            color: GameTokens.quiet,
                            fontSize: 12,
                          ),
                        ),
                      ]),
                      const SizedBox(height: 16),
                      _section('CATALOG & CONNECTION', [
                        Text(
                          viewModel.catalogStatus,
                          style: const TextStyle(
                            color: GameTokens.paper,
                            fontSize: 12,
                          ),
                        ),
                        if (viewModel.catalogError != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              viewModel.catalogError!,
                              style: const TextStyle(
                                color: GameTokens.quiet,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        if (viewModel.canReloadCatalog) ...[
                          const SizedBox(height: 10),
                          _button(
                            'Reload catalog',
                            viewModel.isLoading ? null : viewModel.loadCatalog,
                          ),
                        ],
                        if (viewModel.sessionStarted)
                          const Padding(
                            padding: EdgeInsets.only(top: 6),
                            child: Text(
                              'Catalog updates apply next launch.',
                              style: TextStyle(
                                color: GameTokens.quiet,
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ]),
                      const SizedBox(height: 20),
                      const Text('Start again', style: GameTokens.title),
                      const SizedBox(height: 8),
                      const Text(
                        'Clear cards, packs, upgrades, coins and settings. A confirmation is required.',
                        style: TextStyle(color: GameTokens.quiet, fontSize: 12),
                      ),
                      const SizedBox(height: 12),
                      _button(
                        'Clear save data',
                        viewModel.isLoading
                            ? null
                            : () => confirmGameReset(context, viewModel),
                        key: const ValueKey('clear-save'),
                        color: GameTokens.paper,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  Widget _volume(String label, double value, ValueChanged<double> change) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '$label · ${(value * 100).round()}%',
            style: const TextStyle(color: GameTokens.paper),
          ),
          Semantics(
            label: label,
            child: Slider(
              value: value,
              divisions: 20,
              activeColor: GameTokens.gold,
              inactiveColor: GameTokens.outline,
              semanticFormatterCallback: (value) => '${(value * 100).round()}%',
              onChanged: viewModel.isLoading ? null : change,
            ),
          ),
        ],
      );

  Widget _section(String label, List<Widget> children) => GameModalPanel(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: GameTokens.eyebrow.copyWith(color: GameTokens.gold),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    ),
  );
  Widget _button(
    String label,
    VoidCallback? action, {
    Key? key,
    Color color = GameTokens.information,
  }) => SizedBox(
    height: 52,
    child: GameButton(
      buttonKey: key,
      color: color,
      onPressed: action,
      child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
    ),
  );
  Widget _toggle(
    String id,
    String title,
    bool value,
    ValueChanged<bool> change,
  ) => Semantics(
    toggled: value,
    child: _button(
      '$title: ${value ? 'ON' : 'OFF'}',
      viewModel.isLoading ? null : () => change(!value),
      key: ValueKey(id),
      color: value ? GameTokens.purchase : GameTokens.information,
    ),
  );
}

Future<bool> confirmGameReset(BuildContext context, PackViewModel vm) async {
  final confirmed = await showGameDialog<bool>(
    context: context,
    builder: (ctx) => GameDialog(
      title: 'Clear save?',
      content: const Text(
        'Delete all progress, including coins, packs, cards, upgrades, permanent Special Cards, lifetime discoveries, rebirths, permanent bonuses and settings. This cannot be undone.',
        style: TextStyle(color: GameTokens.paper),
      ),
      actions: [
        GameButton(
          color: GameTokens.information,
          onPressed: () => dismissGameModal(ctx, false),
          child: const Text('Cancel'),
        ),
        GameButton(
          buttonKey: const ValueKey('confirm-reset'),
          color: GameTokens.paper,
          onPressed: () => dismissGameModal(ctx, true),
          child: const Text('Clear'),
        ),
      ],
    ),
  );
  if (confirmed != true) return false;
  await vm.clearSave();
  return vm.saveStatus == 'Save cleared';
}
