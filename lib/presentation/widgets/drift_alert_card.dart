import 'package:flutter/material.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';

import '../../core/theme.dart';
import '../../data/models/drift_result.dart';

/// Card showing behavioral drift detection results.
class DriftAlertCard extends StatelessWidget {
  final DriftResult result;

  const DriftAlertCard({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final driftColor = _driftColor(result.driftPercentage);

    return Card(
      shape: result.isDriftAlert
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                  color: DAITheme.danger.withValues(alpha: 0.5), width: 1.5),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Text(result.isDriftAlert ? '⚠️' : '🔬',
                  style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 8),
              Text('Behavioral Drift',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: DAITheme.textPrimary)),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: driftColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(result.driftLabel,
                    style: TextStyle(
                        color: driftColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 11)),
              ),
            ]),
            const SizedBox(height: 16),

            // Drift gauge
            Center(
              child: CircularPercentIndicator(
                radius: 55,
                lineWidth: 9,
                percent: (result.driftPercentage / 50).clamp(0.0, 1.0),
                center: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${result.driftPercentage.toStringAsFixed(0)}%',
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: driftColor),
                    ),
                    const Text('drift',
                        style: TextStyle(
                            color: DAITheme.textSecondary, fontSize: 10)),
                  ],
                ),
                progressColor: driftColor,
                backgroundColor: driftColor.withValues(alpha: 0.12),
                circularStrokeCap: CircularStrokeCap.round,
                animation: true,
                animationDuration: 600,
              ),
            ),

            // Cosine similarity
            const SizedBox(height: 12),
            Center(
              child: Text(
                'Pattern similarity: ${(result.cosineSimilarity * 100).toStringAsFixed(1)}%',
                style: const TextStyle(
                    color: DAITheme.textSecondary, fontSize: 12),
              ),
            ),

            // Dimension changes
            if (result.dimensionChanges.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('Dimension Changes',
                  style: TextStyle(
                      color: DAITheme.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              ...result.dimensionChanges.entries.map(
                  (e) => _changeRow(e.key, e.value)),
            ],

            // Alert message
            if (result.isDriftAlert) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: DAITheme.danger.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: DAITheme.danger.withValues(alpha: 0.2)),
                ),
                child: const Row(children: [
                  Icon(Icons.psychology_alt,
                      color: DAITheme.danger, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Your behavior pattern has shifted significantly. '
                      'This could indicate a stress event or lifestyle change.',
                      style: TextStyle(
                          color: DAITheme.textPrimary, fontSize: 12),
                    ),
                  ),
                ]),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _changeRow(String label, double change) {
    final isIncrease = change > 0;
    final color = isIncrease ? DAITheme.danger : DAITheme.success;
    final arrow = isIncrease ? '↑' : '↓';

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(children: [
        Expanded(
            child: Text(label,
                style: const TextStyle(
                    color: DAITheme.textSecondary, fontSize: 11))),
        Text(
          '$arrow ${change.abs().toStringAsFixed(0)}%',
          style: TextStyle(
              color: change.abs() < 5
                  ? DAITheme.textSecondary
                  : color,
              fontWeight: FontWeight.bold,
              fontSize: 11),
        ),
      ]),
    );
  }

  Color _driftColor(double pct) {
    if (pct >= 40) return DAITheme.danger;
    if (pct >= 25) return DAITheme.warning;
    if (pct >= 10) return DAITheme.secondary;
    return DAITheme.success;
  }
}
