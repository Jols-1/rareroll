import 'package:flutter/material.dart';

import '../../../core/theme/game_motion.dart';
import '../../../core/theme/game_tokens.dart';
import 'widgets/title_scene.dart';

/// Visible only while the application's real initialization future is pending.
class GameLoadingScreen extends StatefulWidget {
  const GameLoadingScreen({super.key, required this.status});
  final String status;
  @override
  State<GameLoadingScreen> createState() => _GameLoadingScreenState();
}

class _GameLoadingScreenState extends State<GameLoadingScreen>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: GameMotion.loadingCycle,
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (GameMotion.enabled(context)) {
      _controller.repeat(reverse: true);
    } else {
      _controller.stop();
      _controller.value = .5;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: TitleScene(
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 66, 28, 40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const RareRollLogo(),
                const SizedBox(height: 18),
                const TitleDisplay(),
                const SizedBox(height: 28),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    widget.status,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: GameTokens.paper,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Center(
                  child: Semantics(
                    label: 'Loading',
                    child: ExcludeSemantics(
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) => Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < 4; i++)
                              Container(
                                width: 24,
                                height: 12,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      GameMotion.enabled(context) &&
                                          (_controller.value * 4).floor().clamp(
                                                0,
                                                3,
                                              ) ==
                                              i
                                      ? GameTokens.gold
                                      : GameTokens.woodLight,
                                  border: Border.all(
                                    color: GameTokens.outline,
                                    width: 2,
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
          ),
        ),
      ),
    ),
  );
}
