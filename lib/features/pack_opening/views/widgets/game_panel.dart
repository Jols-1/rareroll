import 'package:flutter/material.dart';

import '../../../../core/theme/rare_roll_theme.dart';
import '../../../../core/theme/game_tokens.dart';
import '../../../../core/theme/game_motion.dart';
import 'game_surface.dart';
import 'game_audio_scope.dart';
import '../../services/game_audio.dart';

/// Exact prices and the existing coin artwork share the same physical control.
class GamePurchaseButton extends StatelessWidget {
  const GamePurchaseButton({
    super.key,
    required this.buttonKey,
    required this.onPressed,
    this.price,
    this.label = 'Buy',
  });
  final Key buttonKey;
  final VoidCallback? onPressed;
  final int? price;
  final String label;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 52,
    child: GameButton(
      buttonKey: buttonKey,
      onPressed: onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (price != null) ...[
            const SizedBox(width: 18, height: 18, child: GameCoinMark()),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                price == null ? label : '$label · $price coins',
                style: GameTokens.action.copyWith(fontSize: 15),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Physical control with a fixed footprint and a compressible lower edge.
class GameButton extends StatefulWidget {
  const GameButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.buttonKey,
    this.pressSound = true,
    this.color = GameTokens.purchase,
  });
  final Widget child;
  final VoidCallback? onPressed;
  final Key? buttonKey;
  final bool pressSound;
  final Color color;
  @override
  State<GameButton> createState() => _GameButtonState();
}

class _GameButtonState extends State<GameButton> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final face = enabled ? widget.color : GameTokens.unavailable;
    const shape = BeveledRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(GameTokens.cut)),
      side: BorderSide(
        color: GameTokens.outline,
        width: GameTokens.outlineWidth,
      ),
    );
    return Listener(
      onPointerDown: (_) => setState(() => _down = true),
      onPointerUp: (_) => setState(() => _down = false),
      onPointerCancel: (_) => setState(() => _down = false),
      child: DecoratedBox(
        decoration: const ShapeDecoration(
          color: GameTokens.outline,
          shape: shape,
        ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: GameTokens.buttonDepth),
          child: AnimatedSlide(
            offset: _down && enabled ? const Offset(0, .07) : Offset.zero,
            duration: GameMotion.enabled(context)
                ? GameMotion.press
                : Duration.zero,
            child: FilledButton(
              key: widget.buttonKey,
              onPressed: !enabled
                  ? null
                  : () {
                      if (widget.pressSound) {
                        GameAudioScope.of(context)?.play(GameSound.button);
                      }
                      widget.onPressed!();
                    },
              style: FilledButton.styleFrom(
                shape: shape,
                backgroundColor: face,
                foregroundColor: GameTokens.outline,
                disabledBackgroundColor: face,
                disabledForegroundColor: GameTokens.quiet,
                elevation: 0,
                minimumSize: const Size(48, 44),
                padding: EdgeInsets.zero,
                textStyle: GameTokens.action,
              ),
              child: Ink(
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: Colors.white.withValues(alpha: .35),
                      width: GameTokens.bevel,
                    ),
                    bottom: BorderSide(
                      color: Colors.black.withValues(alpha: .2),
                      width: GameTokens.bevel,
                    ),
                  ),
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    child: widget.child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The common surface for the desk, shop and progression screens.
class GamePanel extends StatelessWidget {
  const GamePanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.accent,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? accent;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: Ink(
      decoration: BoxDecoration(
        color: GameTokens.hud.withValues(alpha: .96),
        border: Border(
          top: BorderSide(
            color: (accent ?? GameTokens.quiet).withValues(alpha: .35),
          ),
          left: BorderSide(color: accent ?? const Color(0xFF746454), width: 4),
          right: const BorderSide(color: GameTokens.outline, width: 2),
          bottom: const BorderSide(color: GameTokens.outline, width: 4),
        ),
      ),
      child: Padding(padding: padding, child: child),
    ),
  );
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {super.key, this.subtitle, this.trailing});
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: const TextStyle(color: RareRollColors.muted)),
        ],
      ],
    ),
  );
}

class GameBadge extends StatelessWidget {
  const GameBadge(
    this.label, {
    super.key,
    this.color = RareRollColors.mint,
    this.icon,
  });
  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(2),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}
