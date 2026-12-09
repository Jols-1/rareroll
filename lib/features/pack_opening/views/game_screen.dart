import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../core/theme/game_tokens.dart';
import '../view_models/pack_view_model.dart';
import 'collection_screen.dart';
import 'special_cards_screen.dart';
import 'upgrades_screen.dart';
import 'settings_screen.dart';
import 'rebirth_screen.dart';
import 'widgets/game_desk.dart';
import 'widgets/stage_hud.dart';
import 'widgets/game_scene.dart';
import 'widgets/game_modal.dart';
import 'widgets/game_audio_scope.dart';
import '../services/game_audio.dart';
import 'widgets/game_surface.dart';
import 'widgets/game_motion_widgets.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.viewModel});
  final PackViewModel viewModel;
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with WidgetsBindingObserver
    implements TickerProvider {
  // A covered route mutes decorative tickers. Foreground gameplay must keep
  // working in Settings/dialogs; lifecycle suspension below still stops it.
  // PackViewModel owns/disposes this sole clock through start/stopAutoTicker.
  @override
  Ticker createTicker(TickerCallback onTick) =>
      Ticker(onTick, debugLabel: 'RareRoll foreground automation');
  int _tabIndex = 0;
  String? _worldId;
  void _worldChanged() {
    final id = widget.viewModel.currentWorld.id;
    if (id == _worldId) return;
    _worldId = id;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Entered ${widget.viewModel.currentWorld.name}'),
        duration: const Duration(seconds: 3),
        persist: false,
        backgroundColor: GameTokens.hud,
      ),
      snackBarAnimationStyle: widget.viewModel.reducedMotion
          ? AnimationStyle.noAnimation
          : const AnimationStyle(
              duration: Duration(milliseconds: 250),
              reverseDuration: Duration(milliseconds: 250),
            ),
    );
  }

  static const _labels = ['Packs', 'Upgrades', 'Collection', 'Special Cards'];
  static const _locations = [
    GameLocation.table,
    GameLocation.workshop,
    GameLocation.archive,
    GameLocation.helpers,
  ];
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _worldId = widget.viewModel.currentWorld.id;
    widget.viewModel.addListener(_worldChanged);
    widget.viewModel.setAutomationSuspended(false);
    widget.viewModel.startAutoTicker(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    widget.viewModel.setAutomationSuspended(state != AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_worldChanged);
    WidgetsBinding.instance.removeObserver(this);
    widget.viewModel.stopAutoTicker();
    widget.viewModel.forceSave();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, child) => GameScene(
        location: _locations[_tabIndex],
        showTableDepth: true,
        world: widget.viewModel.currentWorld,
        child: child!,
      ),
      child: SafeArea(
        child: Column(
          children: [
            _hud(context),
            StageHud(viewModel: widget.viewModel),
            Expanded(
              child: GameTabTransition(
                index: _tabIndex,
                child: IndexedStack(
                  index: _tabIndex,
                  children: [
                    TickerMode(
                      enabled: _tabIndex == 0,
                      child: GameDesk(viewModel: widget.viewModel),
                    ),
                    TickerMode(
                      enabled: _tabIndex == 1,
                      child: UpgradesScreen(
                        viewModel: widget.viewModel,
                        embedded: true,
                      ),
                    ),
                    TickerMode(
                      enabled: _tabIndex == 2,
                      child: CollectionScreen(
                        viewModel: widget.viewModel,
                        embedded: true,
                      ),
                    ),
                    TickerMode(
                      enabled: _tabIndex == 3,
                      child: SpecialCardsScreen(
                        viewModel: widget.viewModel,
                        embedded: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _dock(),
          ],
        ),
      ),
    ),
  );

  Widget _hud(BuildContext context) => Container(
    height: GameTokens.hudHeight,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: const BoxDecoration(
      color: GameTokens.hud,
      border: Border(bottom: BorderSide(color: GameTokens.outline, width: 4)),
    ),
    child: Row(
      children: [
        IconButton(
          tooltip: 'Back to menu',
          icon: const Icon(Icons.home_rounded, color: GameTokens.paper),
          onPressed: () => Navigator.of(context).pop(),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: ListenableBuilder(
            listenable: widget.viewModel,
            builder: (context, _) => Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: const BoxDecoration(
                color: GameTokens.outline,
                border: Border(
                  top: BorderSide(color: Color(0xFF56606A), width: 2),
                  bottom: BorderSide(color: Color(0xFF11191E), width: 3),
                ),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 24, height: 28, child: GameCoinMark()),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: GameCoins(value: widget.viewModel.coins),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Rebirth',
          icon: const Icon(Icons.autorenew_rounded, color: GameTokens.gold),
          onPressed: () => Navigator.of(context).push(
            gameRoute<void>(
              context,
              (_) => RebirthScreen(viewModel: widget.viewModel),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Settings',
          icon: const Icon(Icons.settings_rounded, color: GameTokens.quiet),
          onPressed: () => Navigator.of(context).push(
            gameRoute<void>(
              context,
              (_) => SettingsScreen(viewModel: widget.viewModel),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _dock() => Container(
    height: GameTokens.dockHeight,
    padding: const EdgeInsets.fromLTRB(6, 5, 6, 4),
    decoration: const BoxDecoration(
      color: GameTokens.hud,
      border: Border(top: BorderSide(color: GameTokens.outline, width: 4)),
    ),
    child: Row(
      children: [
        for (var i = 0; i < _labels.length; i++)
          Expanded(
            child: Semantics(
              selected: i == _tabIndex,
              child: GamePress(
                child: TextButton(
                  key: ValueKey('room-$i'),
                  onPressed: () {
                    if (_tabIndex != i) {
                      GameAudioScope.of(context)?.play(GameSound.button);
                    }
                    setState(() => _tabIndex = i);
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 1,
                      vertical: 3,
                    ),
                    foregroundColor: i == _tabIndex
                        ? GameTokens.paper
                        : GameTokens.quiet,
                    backgroundColor: i == _tabIndex
                        ? const Color(0xFF48505A)
                        : Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(7),
                      side: BorderSide(
                        color: i == _tabIndex
                            ? GameTokens.gold
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GameRoomIcon(location: _locations[i], size: 35),
                      const SizedBox(height: 3),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _labels[i],
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
