import 'package:flutter/material.dart';

import '../../../../core/theme/rare_roll_theme.dart';
import '../../../../core/theme/game_motion.dart';
import '../../view_models/pack_view_model.dart';
import 'pixel_art.dart';

class PackButton extends StatefulWidget {
  const PackButton({
    super.key,
    required this.onTap,
    required this.width,
    this.stackCount = 1,
    this.tierId = 'beginner',
    this.reducedMotion = false,
    this.progress = 0,
    this.feedback,
    this.onTapAt,
  });
  final VoidCallback onTap;
  final double width;
  final int stackCount;
  final String tierId;
  final bool reducedMotion;
  final double progress;
  final GameFeedback? feedback;
  final ValueChanged<Offset>? onTapAt;

  @override
  State<PackButton> createState() => _PackButtonState();
}

class _PackButtonState extends State<PackButton>
    with SingleTickerProviderStateMixin {
  Offset? _tapPoint;
  late final _controller = AnimationController(
    vsync: this,
    duration: GameMotion.impact,
    value: 1,
  );

  @override
  void didUpdateWidget(PackButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reducedMotion || !GameMotion.enabled(context)) {
      _controller.stop();
      _controller.value = 1;
      return;
    }
    if (widget.feedback != oldWidget.feedback &&
        (widget.feedback?.progress ?? 0) > 0 &&
        !widget.reducedMotion &&
        GameMotion.enabled(context) &&
        TickerMode.valuesOf(context).enabled) {
      _controller.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.reducedMotion || !GameMotion.enabled(context)) {
      _controller.stop();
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
    label: 'Tap card pack',
    button: true,
    onTap: _tap,
    excludeSemantics: true,
    child: Listener(
      onPointerDown: (event) => _tapPoint = event.position,
      onPointerCancel: (_) => _tapPoint = null,
      onPointerUp: (_) => Future.microtask(() => _tapPoint = null),
      child: TextButton(
        key: const ValueKey('pack-button'),
        onPressed: _tap,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.all(12),
          shape: const RoundedRectangleBorder(),
          foregroundColor: RareRollColors.mint,
        ),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final t = _controller.value;
            final pulse = t < .45
                ? GameMotion.impactCurve.transform(t / .45)
                : 1 - GameMotion.impactCurve.transform((t - .45) / .55);
            final manual = widget.feedback?.kind == GameFeedbackKind.manual;
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..translateByDouble(0, pulse * (manual ? 3 : 1), 0, 1)
                ..rotateZ(pulse * (manual ? -.025 : 0))
                ..scaleByDouble(
                  1 + pulse * .015,
                  1 - pulse * (manual ? .07 : .025),
                  1,
                  1,
                ),
              child: child,
            );
          },
          child: SizedBox(
            width: widget.width + 16,
            height: widget.width * 1.5 + 16,
            child: Stack(
              children: [
                for (
                  var layer = (widget.stackCount - 1).clamp(0, 2);
                  layer >= 0;
                  layer--
                )
                  Positioned(
                    top: 8 + layer * 4,
                    left: 8 + layer * 4,
                    width: widget.width,
                    child: Opacity(
                      opacity: layer == 0 ? 1 : 0.5,
                      child: PixelArt(
                        packTierId: widget.tierId,
                        openingProgress: layer == 0 ? widget.progress : 0,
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

  void _tap() {
    final point = _tapPoint;
    _tapPoint = null;
    if (point != null && widget.onTapAt != null) {
      widget.onTapAt!(point);
    } else {
      widget.onTap();
    }
  }
}
