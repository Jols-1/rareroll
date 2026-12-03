import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/game_motion.dart';
import '../../../../core/theme/game_tokens.dart';
import '../../view_models/pack_view_model.dart';

/// One replaceable tap accent, with ten particles maximum and no queue.
class PackTapFeedback extends StatefulWidget {
  const PackTapFeedback({
    super.key,
    required this.feedback,
    required this.center,
  });
  final GameFeedback? feedback;
  final Offset center;
  @override
  State<PackTapFeedback> createState() => _PackTapFeedbackState();
}

class _PackTapFeedbackState extends State<PackTapFeedback>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: GameMotion.tapFeedback,
    value: 1,
  );
  GameFeedback? _shown;
  Widget? _floatingLabel;
  @override
  void didUpdateWidget(PackTapFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    final event = widget.feedback;
    if (event == oldWidget.feedback ||
        event == null ||
        event.progress <= 0 ||
        !GameMotion.enabled(context) ||
        !TickerMode.valuesOf(context).enabled) {
      return;
    }
    if (event.kind == GameFeedbackKind.automatic &&
        _clock.isAnimating &&
        _clock.value < .45) {
      return;
    }
    _shown = event;
    final manual = event.kind == GameFeedbackKind.manual;
    _floatingLabel = MediaQuery.withNoTextScaling(
      child: Text(
        '${manual ? '' : 'AUTO '}+${event.progress}',
        textDirection: TextDirection.ltr,
        style: TextStyle(
          inherit: false,
          fontFamily: GameTokens.displayFont,
          fontSize: manual ? 24 : 19,
          color: manual ? GameTokens.gold : GameTokens.information,
          shadows: const [
            Shadow(color: GameTokens.outline, offset: Offset(1, 2)),
          ],
        ),
      ),
    );
    _clock.forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!GameMotion.enabled(context) || !TickerMode.valuesOf(context).enabled) {
      _clock.stop();
      _clock.value = 1;
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: _TapPainter(_clock, _shown, widget.center),
            ),
          ),
          if (_floatingLabel != null)
            Positioned(
              left: _tapOrigin(_shown!, widget.center).dx,
              top: _tapOrigin(_shown!, widget.center).dy,
              child: AnimatedBuilder(
                animation: _clock,
                child: _floatingLabel,
                builder: (context, child) => Transform.translate(
                  offset: Offset(0, -38 * _clock.value),
                  child: FractionalTranslation(
                    translation: const Offset(-.5, -.5),
                    child: Opacity(opacity: 1 - _clock.value, child: child),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _TapPainter extends CustomPainter {
  _TapPainter(this.clock, this.event, this.center) : super(repaint: clock);
  final Animation<double> clock;
  final GameFeedback? event;
  final Offset center;
  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value;
    if (event == null || t >= 1) return;
    final manual = event!.kind == GameFeedbackKind.manual;
    final color = manual ? GameTokens.gold : GameTokens.information;
    final p = Paint()..isAntiAlias = false;
    final origin = _tapOrigin(event!, center);
    final particleTime = (t * 1.8).clamp(0.0, 1.0);
    for (var i = 0; i < (manual ? 10 : 3); i++) {
      final angle =
          i * math.pi * 2 / (manual ? 10 : 3) + event!.serial % 5 * .13;
      final radius = particleTime * (manual ? 38 + i % 3 * 5 : 30);
      final point =
          origin + Offset(math.cos(angle) * radius, math.sin(angle) * radius);
      p.color = color.withValues(alpha: 1 - particleTime);
      if (manual) {
        p.strokeWidth = 2;
        canvas.drawLine(
          point,
          point +
              Offset(math.cos(angle), math.sin(angle)) *
                  (7 * (1 - particleTime)),
          p,
        );
      }
      canvas.drawRect(
        Rect.fromCenter(center: point, width: i.isEven ? 4 : 2, height: 4),
        p,
      );
    }
    if (manual && t < .18) {
      p.color = GameTokens.paper.withValues(alpha: 1 - t / .18);
      canvas.drawRect(Rect.fromCenter(center: origin, width: 14, height: 2), p);
      canvas.drawRect(Rect.fromCenter(center: origin, width: 2, height: 14), p);
    }
  }

  @override
  bool shouldRepaint(_TapPainter old) =>
      old.event != event || old.center != center;
}

Offset _tapOrigin(GameFeedback event, Offset center) {
  final position = event.tapPosition;
  return position == null
      ? center + const Offset(0, -35)
      : Offset(position.x, position.y);
}

/// Transient receipts above the navigator so finds-sheet sales remain visible.
/// Events are emitted only by successful transactions, never by loading a save.
class GameTransactionFeedback extends StatefulWidget {
  const GameTransactionFeedback({
    super.key,
    required this.viewModel,
    required this.child,
  });
  final PackViewModel viewModel;
  final Widget child;
  @override
  State<GameTransactionFeedback> createState() =>
      _GameTransactionFeedbackState();
}

class _GameTransactionFeedbackState extends State<GameTransactionFeedback>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: GameMotion.transaction,
    value: 1,
  );
  int _seen = 0;
  GameFeedback? _shown;
  @override
  void initState() {
    super.initState();
    _seen = widget.viewModel.feedback?.serial ?? 0;
    widget.viewModel.addListener(_changed);
  }

  void _changed() {
    final event = widget.viewModel.feedback;
    if (event == null) {
      _clock.stop();
      _clock.value = 1;
      return;
    }
    if (event.serial == _seen) return;
    _seen = event.serial;
    if (!mounted || !GameMotion.enabled(context)) return;
    if (event.completedStage != null ||
        event.earnings > 0 ||
        event.kind == GameFeedbackKind.purchase ||
        event.discoveries > 0 ||
        event.coinDelta < 0) {
      setState(() => _shown = event);
      _clock.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(GameTransactionFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel.removeListener(_changed);
      widget.viewModel.addListener(_changed);
      _seen = widget.viewModel.feedback?.serial ?? 0;
      _clock.stop();
      _clock.value = 1;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!GameMotion.enabled(context)) {
      _clock.stop();
      _clock.value = 1;
    }
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_changed);
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      widget.child,
      Positioned.fill(
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _TransactionPainter(
                  _clock,
                  _shown,
                  MediaQuery.paddingOf(context).top,
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _TransactionPainter extends CustomPainter {
  _TransactionPainter(this.clock, this.event, this.safeTop)
    : super(repaint: clock);
  final Animation<double> clock;
  final GameFeedback? event;
  final double safeTop;
  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value;
    if (event == null || t >= 1) return;
    final p = Paint()..isAntiAlias = false;
    final gain = event!.earnings > 0;
    if (gain) {
      final start = Offset(size.width * .64, size.height * .63);
      final end = Offset(105, safeTop + 30);
      for (var i = 0; i < 6; i++) {
        final travel = Curves.easeInOutCubic.transform(
          ((t - i * .045) / .7).clamp(0.0, 1.0),
        );
        final point =
            Offset.lerp(start + Offset((i - 3) * 9, i * 5), end, travel)! +
            Offset(math.sin(travel * math.pi) * 35, 0);
        p.color = GameTokens.outline.withValues(alpha: 1 - t);
        canvas.drawRect(Rect.fromCenter(center: point, width: 9, height: 9), p);
        p.color = GameTokens.gold.withValues(alpha: 1 - t);
        canvas.drawRect(Rect.fromCenter(center: point, width: 5, height: 7), p);
      }
      _label(
        canvas,
        '+${event!.earnings} coins',
        start + Offset(-55, -24 - 25 * t),
        GameTokens.gold.withValues(alpha: 1 - t),
        21,
      );
    } else if (event!.coinDelta < 0 ||
        event!.kind == GameFeedbackKind.purchase) {
      _label(
        canvas,
        'Purchased',
        Offset(size.width / 2 - 45, safeTop + 153 - 10 * t),
        GameTokens.purchase.withValues(alpha: 1 - t),
        19,
      );
    }
    if (event!.completedStage != null) {
      _label(
        canvas,
        'STAGE ${event!.completedStage} COMPLETE',
        Offset(size.width / 2 - 95, size.height * .20 - 12 * t),
        GameTokens.gold.withValues(alpha: 1 - t),
        18,
      );
      if (event!.milestoneCoins > 0) {
        _label(
          canvas,
          '+${event!.milestoneCoins} milestone coins',
          Offset(size.width / 2 - 95, size.height * .20 + 23 - 12 * t),
          GameTokens.paper.withValues(alpha: 1 - t),
          16,
        );
      }
    } else if (event!.discoveries > 0) {
      _label(
        canvas,
        event!.discoveries == 1
            ? 'NEW CARD'
            : '${event!.discoveries} NEW CARDS',
        Offset(size.width / 2 - 50, size.height * .22 - 12 * t),
        GameTokens.paper.withValues(alpha: 1 - t),
        18,
      );
    }
  }

  @override
  bool shouldRepaint(_TransactionPainter old) =>
      old.event != event || old.safeTop != safeTop;
}

void _label(
  Canvas canvas,
  String text,
  Offset at,
  Color color,
  double fontSize,
) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: GameTokens.displayFont,
        fontSize: fontSize,
        color: color,
        shadows: const [
          Shadow(color: GameTokens.outline, offset: Offset(1, 2)),
        ],
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  painter.paint(canvas, at);
  painter.dispose();
}

/// Flashes the track edge without tweening or delaying the authoritative fill.
class GameProgressFlash extends StatefulWidget {
  const GameProgressFlash({
    super.key,
    required this.progress,
    required this.completion,
    required this.child,
  });
  final int progress, completion;
  final Widget child;
  @override
  State<GameProgressFlash> createState() => _GameProgressFlashState();
}

class _GameProgressFlashState extends State<GameProgressFlash>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: GameMotion.progressFlash,
    value: 1,
  );
  @override
  void didUpdateWidget(GameProgressFlash oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.progress != widget.progress ||
            oldWidget.completion != widget.completion) &&
        GameMotion.enabled(context) &&
        TickerMode.valuesOf(context).enabled) {
      _clock.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!GameMotion.enabled(context) || !TickerMode.valuesOf(context).enabled) {
      _clock.stop();
      _clock.value = 1;
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _clock,
    child: widget.child,
    builder: (context, child) => DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border.all(
          color: GameTokens.paper.withValues(alpha: (1 - _clock.value) * .8),
          width: 2,
        ),
      ),
      child: child,
    ),
  );
}
