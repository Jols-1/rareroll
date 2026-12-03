import 'package:flutter/widgets.dart';

import '../../services/game_audio.dart';
import '../../view_models/pack_view_model.dart';

const gameAudioRoute = '/game';

class GameAudioNavigation extends NavigatorObserver {
  GameAudioNavigation(this.audio);
  final GameAudio audio;
  final Set<Route<dynamic>> _gameRoutes = {};

  void _changed(Route<dynamic>? added, Route<dynamic>? removed) {
    _gameRoutes.remove(removed);
    if (added?.settings.name == gameAudioRoute) _gameRoutes.add(added!);
    audio.setScene(inGame: _gameRoutes.isNotEmpty);
    if (added is PopupRoute ||
        removed is PopupRoute ||
        (added is PageRoute && !added.isFirst) ||
        removed is PageRoute) {
      audio.arm();
      audio.play(GameSound.button);
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _changed(route, null);
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _changed(null, route);
  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _changed(null, route);
  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _changed(newRoute, oldRoute);
}

class GameAudioScope extends StatefulWidget {
  const GameAudioScope({
    super.key,
    required this.audio,
    required this.viewModel,
    required this.child,
  });
  final GameAudio audio;
  final PackViewModel viewModel;
  final Widget child;

  static GameAudio? of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_AudioProvider>()?.audio;

  @override
  State<GameAudioScope> createState() => _GameAudioScopeState();
}

class _GameAudioScopeState extends State<GameAudioScope>
    with WidgetsBindingObserver {
  int? _serial;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    widget.audio.foreground(
      lifecycle == null || lifecycle == AppLifecycleState.resumed,
    );
    _serial = widget.viewModel.feedback?.serial;
    _sync();
    widget.viewModel.addListener(_sync);
  }

  @override
  void didUpdateWidget(GameAudioScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel.removeListener(_sync);
      _serial = widget.viewModel.feedback?.serial;
      widget.viewModel.addListener(_sync);
      _sync();
    }
  }

  void _sync() {
    final vm = widget.viewModel;
    final audio = widget.audio;
    audio.setVolumes(vm.musicVolume, vm.effectsVolume);
    final event = vm.feedback;
    if (event == null || event.serial == _serial) return;
    _serial = event.serial;
    switch (event.kind) {
      case GameFeedbackKind.manual:
        audio.arm();
        if (event.completed) {
          audio.play(GameSound.open);
        } else {
          audio.tap();
        }
      case GameFeedbackKind.sale:
        audio.play(GameSound.sell);
        if (event.earnings > 0) audio.coinAfterSale();
      case GameFeedbackKind.purchase:
        audio.play(event.upgrade ? GameSound.upgrade : GameSound.button);
      case GameFeedbackKind.automatic:
        break;
    }
    if (!event.completed) return;
    final cards = vm.lastRewards;
    final cue = event.completedStage != null
        ? GameSound.stageComplete
        : vm.lastHelper != null
        ? GameSound.special
        : cards.any((card) => card.rarity.id == 'legendary')
        ? GameSound.legendary
        : cards.any((card) => card.rarity.id == 'epic')
        ? GameSound.epic
        : event.discoveries > 0
        ? GameSound.discovery
        : null;
    if (cue != null) audio.play(cue);
    if (event.earnings > 0) audio.coinAfterSale();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      widget.audio.foreground(state == AppLifecycleState.resumed);

  @override
  void dispose() {
    widget.viewModel.removeListener(_sync);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _AudioProvider(
    audio: widget.audio,
    child: Listener(
      onPointerDown: (_) {
        if (!widget.viewModel.isLoading) widget.audio.arm();
      },
      child: widget.child,
    ),
  );
}

class _AudioProvider extends InheritedWidget {
  const _AudioProvider({required this.audio, required super.child});
  final GameAudio audio;
  @override
  bool updateShouldNotify(_AudioProvider oldWidget) => audio != oldWidget.audio;
}
