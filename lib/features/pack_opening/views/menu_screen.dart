import 'package:flutter/material.dart';

import '../../../core/theme/game_tokens.dart';
import '../view_models/pack_view_model.dart';
import 'game_screen.dart';
import 'settings_screen.dart';
import 'widgets/game_modal.dart';
import 'widgets/game_audio_scope.dart';
import 'widgets/game_panel.dart';
import 'widgets/title_scene.dart';
import 'widgets/visible_game_builder.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key, required this.viewModel});
  final PackViewModel viewModel;
  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  bool _opening = false;
  Future<void> _open(WidgetBuilder builder, {String? name}) async {
    if (_opening) return;
    setState(() => _opening = true);
    await Navigator.of(context)
        .push(gameRoute<void>(context, builder, name: name));
    if (mounted) setState(() => _opening = false);
  }

  @override
  Widget build(BuildContext context) => VisibleGameBuilder(
    listenable: widget.viewModel,
    select: () => (
      widget.viewModel.hasProgress,
      widget.viewModel.isLoading,
      widget.viewModel.saveStatus,
      widget.viewModel.saveBlocked,
    ),
    builder: (context) {
      final vm = widget.viewModel;
      return Scaffold(
        body: TitleScene(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(28, 66, 28, 50),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'WELCOME TO THE TABLE',
                      textAlign: TextAlign.center,
                      style: GameTokens.eyebrow,
                    ),
                    const SizedBox(height: 12),
                    const RareRollLogo(),
                    const Text(
                      'One more discovery.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: GameTokens.paper, fontSize: 16),
                    ),
                    const SizedBox(height: 16),
                    const TitleDisplay(),
                    const SizedBox(height: 22),
                    SizedBox(
                      height: 62,
                      child: GameButton(
                        buttonKey: const ValueKey('start-game'),
                        onPressed: vm.isLoading || _opening
                            ? null
                            : () => _open(
                                (_) => GameScreen(viewModel: vm),
                                name: gameAudioRoute,
                              ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            vm.hasProgress ? 'CONTINUE' : 'PLAY',
                            style: GameTokens.action.copyWith(
                              fontSize: 24,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (vm.hasProgress) ...[
                          Expanded(
                            child: SizedBox(
                              height: 52,
                              child: GameButton(
                                buttonKey: const ValueKey('new-game'),
                                color: GameTokens.paper,
                                onPressed: _opening || vm.isLoading
                                    ? null
                                    : () async {
                                        final reset = await confirmGameReset(
                                          context,
                                          vm,
                                        );
                                        if (reset && mounted) {
                                          await _open(
                                            (_) => GameScreen(viewModel: vm),
                                            name: gameAudioRoute,
                                          );
                                        }
                                      },
                                child: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text('New game'),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: SizedBox(
                            height: 52,
                            child: GameButton(
                              color: GameTokens.information,
                              onPressed: _opening
                                  ? null
                                  : () => _open(
                                      (_) => SettingsScreen(viewModel: vm),
                                    ),
                              child: const Text('Settings'),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      vm.saveStatus ?? 'Progress stays on this device',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: vm.saveBlocked
                            ? GameTokens.gold
                            : GameTokens.quiet,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
