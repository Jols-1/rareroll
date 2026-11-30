import 'package:flutter/material.dart';

import '../../../../core/theme/rare_roll_theme.dart';
import 'pixel_art.dart';

class PackButton extends StatefulWidget {
  const PackButton({
    super.key,
    required this.onTap,
    required this.width,
    this.stackCount = 1,
  });
  final VoidCallback onTap;
  final double width;
  final int stackCount;

  @override
  State<PackButton> createState() => _PackButtonState();
}

class _PackButtonState extends State<PackButton>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
  );
  late final _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1, end: 0.94), weight: 35),
    TweenSequenceItem(tween: Tween(begin: 0.94, end: 1), weight: 65),
  ]).animate(_controller);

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
    child: ScaleTransition(
      scale: _scale,
      child: TextButton(
        key: const ValueKey('pack-button'),
        onPressed: _tap,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.all(12),
          shape: const RoundedRectangleBorder(),
          foregroundColor: RareRollColors.mint,
        ),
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
                  top: layer * 8,
                  left: layer * 8,
                  width: widget.width,
                  child: Opacity(
                    opacity: layer == 0 ? 1 : 0.5,
                    child: const PixelArt(),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );

  void _tap() {
    if (!MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0);
    }
    widget.onTap();
  }
}
