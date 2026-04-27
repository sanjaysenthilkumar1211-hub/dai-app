import 'package:flutter/material.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';

import '../../core/theme.dart';

/// Animated circular gauge displaying the DAI score (0–100).
class DAIGauge extends StatelessWidget {
  final double score;
  final double size;

  const DAIGauge({super.key, required this.score, this.size = 200});

  @override
  Widget build(BuildContext context) {
    final color = DAITheme.riskColor(score);
    final percent = (score / 100).clamp(0.0, 1.0);

    return CircularPercentIndicator(
      radius: size / 2,
      lineWidth: 14,
      percent: percent,
      center: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            score.toStringAsFixed(0),
            style: TextStyle(
              fontSize: size * 0.22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            'Addiction Score',
            style: TextStyle(
              fontSize: size * 0.08,
              color: DAITheme.textSecondary,
            ),
          ),
        ],
      ),
      progressColor: color,
      backgroundColor: color.withValues(alpha: 0.15),
      circularStrokeCap: CircularStrokeCap.round,
      animation: true,
      animationDuration: 800,
    );
  }
}
