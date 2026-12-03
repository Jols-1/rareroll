import 'package:flutter/material.dart';

import '../../../../core/theme/rare_roll_theme.dart';
import '../../../../core/theme/game_tokens.dart';
import 'game_feedback.dart';

class ProgressMeter extends StatelessWidget {
  const ProgressMeter({
    super.key,
    required this.progress,
    required this.requiredTaps,
    required this.fraction,
    required this.remaining,
    this.completion = 0,
  });
  final int progress;
  final int requiredTaps;
  final double fraction;
  final int remaining;
  final int completion;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 16,
        runSpacing: 6,
        children: [
          Text(
            '$remaining ${remaining == 1 ? 'tap' : 'taps'} to open',
            style: const TextStyle(color: GameTokens.paper, fontSize: 11),
          ),
          Text(
            '$progress / $requiredTaps',
            style: RareRollTheme.heading.copyWith(fontSize: 11),
          ),
        ],
      ),
      const SizedBox(height: 6),
      Semantics(
        label: 'Pack progress',
        value: '$progress of $requiredTaps progress points',
        child: GameProgressFlash(
          progress: progress,
          completion: completion,
          child: Container(
            height: 18,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: GameTokens.outline,
              border: Border.all(color: GameTokens.outline, width: 2),
              boxShadow: const [
                BoxShadow(color: Color(0xFF648080), offset: Offset(0, 2)),
              ],
            ),
            child: LayoutBuilder(
              builder: (context, bounds) => Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: bounds.maxWidth * fraction.clamp(0, 1),
                  decoration: const BoxDecoration(
                    color: GameTokens.gold,
                    border: Border(
                      top: BorderSide(color: GameTokens.paper, width: 2),
                      bottom: BorderSide(color: Color(0xFFAB763E), width: 2),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
