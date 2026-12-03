import 'package:flutter/material.dart';

import '../../../../core/theme/game_motion.dart';
import '../../../../core/theme/game_tokens.dart';

class GamePress extends StatefulWidget {
  const GamePress({super.key, required this.child, this.enabled = true});
  final Widget child;
  final bool enabled;
  @override
  State<GamePress> createState() => _GamePressState();
}

class _GamePressState extends State<GamePress> {
  bool _down = false;
  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) {
      if (widget.enabled) setState(() => _down = true);
    },
    onPointerUp: (_) => setState(() => _down = false),
    onPointerCancel: (_) => setState(() => _down = false),
    child: AnimatedSlide(
      offset: _down && widget.enabled && GameMotion.enabled(context)
          ? const Offset(0, .04)
          : Offset.zero,
      duration: GameMotion.enabled(context) ? GameMotion.press : Duration.zero,
      child: widget.child,
    ),
  );
}

/// Retargets from the displayed integer while semantics always expose real money.
class GameCoins extends StatefulWidget {
  const GameCoins({super.key, required this.value});
  final int value;
  @override
  State<GameCoins> createState() => _GameCoinsState();
}

class _GameCoinsState extends State<GameCoins>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: GameMotion.counter,
  );
  late int _from = widget.value;
  int get _shown =>
      (_from +
              (widget.value - _from) *
                  Curves.easeOut.transform(_controller.value))
          .round();
  @override
  void initState() {
    super.initState();
    _controller.value = 1;
  }

  @override
  void didUpdateWidget(GameCoins oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value) return;
    // didUpdateWidget sees the new target; reconstruct the previous visual value.
    _from =
        (_from +
                (oldWidget.value - _from) *
                    Curves.easeOut.transform(_controller.value))
            .round();
    if (GameMotion.enabled(context) && TickerMode.valuesOf(context).enabled) {
      _controller.forward(from: 0);
    } else {
      _from = widget.value;
      _controller.value = 1;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!GameMotion.enabled(context)) {
      _from = widget.value;
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${widget.value} coins',
    liveRegion: true,
    child: ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => Text(
          '${GameNumbers.compact(_shown)} coins',
          key: const ValueKey('coin-balance'),
          style: GameTokens.counter,
        ),
      ),
    ),
  );
}

class GameTabTransition extends StatefulWidget {
  const GameTabTransition({
    super.key,
    required this.index,
    required this.child,
  });
  final int index;
  final Widget child;
  @override
  State<GameTabTransition> createState() => _GameTabTransitionState();
}

class _GameTabTransitionState extends State<GameTabTransition>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: GameMotion.transition,
    value: 1,
  );
  @override
  void didUpdateWidget(GameTabTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index && GameMotion.enabled(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!GameMotion.enabled(context)) {
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: Tween(begin: .82, end: 1.0).animate(_controller),
    child: widget.child,
  );
}
