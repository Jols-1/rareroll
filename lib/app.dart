import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/theme/rare_roll_theme.dart';
import 'core/theme/game_motion.dart';
import 'features/pack_opening/view_models/pack_view_model.dart';
import 'features/pack_opening/views/menu_screen.dart';
import 'features/pack_opening/views/loading_screen.dart';
import 'features/pack_opening/services/catalog_repository.dart';
import 'features/pack_opening/services/save_repository.dart';
import 'features/pack_opening/services/game_audio.dart';
import 'features/pack_opening/views/widgets/game_audio_scope.dart';
import 'features/pack_opening/views/widgets/game_haptic_feedback.dart';
import 'features/pack_opening/views/widgets/game_feedback.dart';

class RareRollApp extends StatefulWidget {
  const RareRollApp({super.key, this.connectToAdmin = true, this.viewModel});
  final bool connectToAdmin;
  final PackViewModel? viewModel;

  @override
  State<RareRollApp> createState() => _RareRollAppState();
}

class _RareRollAppState extends State<RareRollApp> {
  final _audio = GameAudio();
  late final _audioNavigation = GameAudioNavigation(_audio);
  late final PackViewModel _viewModel;
  late Future<void> _initialization;
  final String _initializationStatus = 'Restoring your collection...';
  @override
  void initState() {
    super.initState();
    _viewModel =
        widget.viewModel ??
        PackViewModel(
          repository: widget.connectToAdmin
              ? CatalogRepository(persistent: true)
              : null,
          saveRepository: SaveRepository(),
        );
    _initialization = _init();
  }

  Future<void> _init() async {
    await Future.wait([_viewModel.loadSave(), _prepareTitleFont()]);
    if (mounted && widget.connectToAdmin) {
      unawaited(_viewModel.synchronizeCatalog());
    }
  }

  Future<void> _prepareTitleFont() async {
    // Prepare one shared display font, not the entire card catalogue.
    try {
      final font = FontLoader('LilitaOne')
        ..addFont(rootBundle.load('assets/fonts/LilitaOne-Regular.ttf'));
      await font.load();
    } catch (_) {
      // A font failure falls back to the framework font; saves still load.
    }
  }

  @override
  void dispose() {
    _audio.dispose();
    if (widget.viewModel == null) _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'RareRoll',
    debugShowCheckedModeBanner: false,
    theme: RareRollTheme.dark,
    navigatorObservers: [_audioNavigation],
    builder: (context, child) => _MotionPreferences(
      viewModel: _viewModel,
      child: GameAudioScope(
        audio: _audio,
        viewModel: _viewModel,
        child: GameHapticFeedback(
          viewModel: _viewModel,
          child: GameTransactionFeedback(viewModel: _viewModel, child: child!),
        ),
      ),
    ),
    home: FutureBuilder<void>(
      future: _initialization,
      builder: (context, snapshot) => AnimatedSwitcher(
        duration: GameMotion.enabled(context)
            ? GameMotion.transition
            : Duration.zero,
        child: snapshot.connectionState == ConnectionState.done
            ? MenuScreen(viewModel: _viewModel)
            : GameLoadingScreen(status: _initializationStatus),
      ),
    ),
  );
}

/// Only preference changes invalidate the root MediaQuery, not every tap/save.
class _MotionPreferences extends StatefulWidget {
  const _MotionPreferences({required this.viewModel, required this.child});
  final PackViewModel viewModel;
  final Widget child;
  @override
  State<_MotionPreferences> createState() => _MotionPreferencesState();
}

class _MotionPreferencesState extends State<_MotionPreferences> {
  late bool _lastReduced;
  @override
  void initState() {
    super.initState();
    _lastReduced = widget.viewModel.reducedMotion;
    widget.viewModel.addListener(_changed);
  }

  void _changed() {
    if (_lastReduced != widget.viewModel.reducedMotion) {
      setState(() => _lastReduced = widget.viewModel.reducedMotion);
    }
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      disableAnimations:
          MediaQuery.disableAnimationsOf(context) ||
          widget.viewModel.reducedMotion,
    ),
    child: widget.child,
  );
}
