import 'package:flutter/material.dart';

import '../../../../core/theme/game_motion.dart';
import '../../../../core/theme/game_tokens.dart';

/// Ignore repeated close taps after the modal has begun its reverse transition.
void dismissGameModal<T>(BuildContext context, [T? result]) {
  if (ModalRoute.of(context)?.isCurrent == true) {
    Navigator.pop(context, result);
  }
}

Route<T> gameRoute<T>(
  BuildContext context,
  WidgetBuilder builder, {
  String? name,
}) => PageRouteBuilder<T>(
  settings: RouteSettings(name: name),
  pageBuilder: (context, animation, secondaryAnimation) => builder(context),
  transitionDuration: GameMotion.enabled(context)
      ? GameMotion.transition
      : Duration.zero,
  reverseTransitionDuration: GameMotion.enabled(context)
      ? GameMotion.transition
      : Duration.zero,
  transitionsBuilder: (context, animation, secondaryAnimation, child) =>
      FadeTransition(
        opacity: Tween(begin: .9, end: 1.0).animate(animation),
        child: child,
      ),
);

Future<T?> showGameDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) => showGeneralDialog<T>(
  context: context,
  barrierDismissible: true,
  barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
  barrierColor: const Color(0xB8241E24),
  transitionDuration: GameMotion.enabled(context)
      ? GameMotion.transition
      : Duration.zero,
  pageBuilder: (context, animation, secondaryAnimation) => builder(context),
  transitionBuilder: (context, animation, secondaryAnimation, child) =>
      FadeTransition(opacity: animation, child: child),
);

class GameModalPanel extends StatelessWidget {
  const GameModalPanel({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: GameTokens.outline,
      boxShadow: [BoxShadow(color: Color(0xAA11191E), offset: Offset(0, 7))],
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 9),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: GameTokens.hud,
          border: Border(
            top: BorderSide(color: GameTokens.woodLight, width: 3),
            left: BorderSide(color: Color(0xFF56606A), width: 3),
          ),
        ),
        child: child,
      ),
    ),
  );
}

class GameDialog extends StatelessWidget {
  const GameDialog({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
  });
  final String title;
  final Widget content;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.transparent,
    elevation: 0,
    insetPadding: const EdgeInsets.all(20),
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: 440,
        maxHeight: MediaQuery.sizeOf(context).height * .85,
      ),
      child: GameModalPanel(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const SizedBox(
                    width: 9,
                    height: 9,
                    child: ColoredBox(color: GameTokens.gold),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: GameTokens.title.copyWith(fontSize: 25),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              content,
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (context, bounds) {
                  final scaler = MediaQuery.textScalerOf(context);
                  final largeText = scaler.scale(17) > 22;
                  final height = largeText ? scaler.scale(17) * 1.1 + 24 : 52.0;
                  if (largeText && bounds.maxWidth < 360) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < actions.length; i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          SizedBox(height: height, child: actions[i]),
                        ],
                      ],
                    );
                  }
                  return Row(
                    children: [
                      for (var i = 0; i < actions.length; i++) ...[
                        if (i > 0) const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(height: height, child: actions[i]),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<T?> showGameSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
}) => showModalBottomSheet<T>(
  context: context,
  builder: builder,
  useSafeArea: true,
  isScrollControlled: isScrollControlled,
  showDragHandle: true,
  backgroundColor: GameTokens.hud,
  sheetAnimationStyle: AnimationStyle(
    duration: GameMotion.enabled(context)
        ? GameMotion.transition
        : Duration.zero,
    reverseDuration: GameMotion.enabled(context)
        ? GameMotion.transition
        : Duration.zero,
  ),
  shape: const BeveledRectangleBorder(
    side: BorderSide(color: GameTokens.outline, width: 4),
  ),
);
