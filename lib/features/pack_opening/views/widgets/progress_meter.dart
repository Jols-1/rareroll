import 'package:flutter/material.dart';

import '../../../../core/theme/rare_roll_theme.dart';

class ProgressMeter extends StatelessWidget {
  const ProgressMeter({
    super.key,
    required this.progress,
    required this.requiredTaps,
    required this.fraction,
    required this.remaining,
  });
  final int progress;
  final int requiredTaps;
  final double fraction;
  final int remaining;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 16,
        runSpacing: 6,
        children: [
          Text('$remaining ${remaining == 1 ? 'tap' : 'taps'} to open'),
          Text('$progress / $requiredTaps', style: RareRollTheme.heading),
        ],
      ),
      const SizedBox(height: 12),
      Semantics(
        label: 'Pack progress',
        value: '$progress of $requiredTaps progress points',
        child: LinearProgressIndicator(
          value: fraction,
          minHeight: 12,
          backgroundColor: RareRollColors.slate,
          color: RareRollColors.mint,
        ),
      ),
    ],
  );
}
