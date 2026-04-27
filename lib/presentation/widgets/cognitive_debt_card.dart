import 'package:flutter/material.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';

import '../../core/theme.dart';
import '../../data/models/cognitive_debt_result.dart';

/// Visual card for the Cognitive Debt Ledger.
class CognitiveDebtCard extends StatelessWidget {
  final CognitiveDebtResult result;

  const CognitiveDebtCard({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final debtColor = _debtColor(result.currentDebt);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Text('💳', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 8),
              Text('Cognitive Debt',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: DAITheme.textPrimary)),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: debtColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(result.debtLabel,
                    style: TextStyle(
                        color: debtColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 11)),
              ),
            ]),
            const SizedBox(height: 16),

            // Debt gauge
            Center(
              child: CircularPercentIndicator(
                radius: 60,
                lineWidth: 10,
                percent: (result.currentDebt / 25).clamp(0.0, 1.0),
                center: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      result.currentDebt.toStringAsFixed(1),
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: debtColor),
                    ),
                    const Text('units',
                        style: TextStyle(
                            color: DAITheme.textSecondary, fontSize: 10)),
                  ],
                ),
                progressColor: debtColor,
                backgroundColor: debtColor.withValues(alpha: 0.15),
                circularStrokeCap: CircularStrokeCap.round,
                animation: true,
                animationDuration: 600,
              ),
            ),
            const SizedBox(height: 16),

            // Debt details
            Row(children: [
              Expanded(
                  child: _miniStat(
                      'Added', '+${result.debtAdded.toStringAsFixed(1)}',
                      DAITheme.danger)),
              Expanded(
                  child: _miniStat(
                      'Repaid', '-${result.debtRepaid.toStringAsFixed(1)}',
                      DAITheme.success)),
              Expanded(
                  child: _miniStat('Fragmented',
                      '${result.fragmentedSessions}', DAITheme.warning)),
              Expanded(
                  child: _miniStat(
                      'Focused', '${result.focusedSessions}',
                      DAITheme.secondary)),
            ]),
            const SizedBox(height: 12),

            // Recovery timer
            if (result.isRecovering)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: DAITheme.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(children: [
                  const Icon(Icons.timer, color: DAITheme.warning, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Focus recovery: ~${result.recoveryMinutesRemaining.toStringAsFixed(0)} min remaining',
                      style: const TextStyle(
                          color: DAITheme.warning, fontSize: 13),
                    ),
                  ),
                ]),
              ),

            // Fragmentation bar
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Fragmentation',
                    style: TextStyle(
                        color: DAITheme.textSecondary, fontSize: 12)),
                Text(
                    '${(result.fragmentationScore * 100).toStringAsFixed(0)}%',
                    style: TextStyle(
                        color: DAITheme.riskColor(
                            result.fragmentationScore * 100),
                        fontWeight: FontWeight.bold,
                        fontSize: 12)),
              ],
            ),
            const SizedBox(height: 4),
            LinearProgressIndicator(
              value: result.fragmentationScore.clamp(0.0, 1.0),
              backgroundColor: DAITheme.warning.withValues(alpha: 0.15),
              valueColor: AlwaysStoppedAnimation(
                  DAITheme.riskColor(result.fragmentationScore * 100)),
              minHeight: 5,
              borderRadius: BorderRadius.circular(3),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniStat(String label, String value, Color color) {
    return Column(children: [
      Text(value,
          style: TextStyle(
              color: color, fontWeight: FontWeight.bold, fontSize: 16)),
      const SizedBox(height: 2),
      Text(label,
          style: const TextStyle(
              color: DAITheme.textSecondary, fontSize: 10)),
    ]);
  }

  Color _debtColor(double debt) {
    if (debt >= 20) return DAITheme.danger;
    if (debt >= 10) return DAITheme.warning;
    if (debt >= 5) return const Color(0xFFFFBE21);
    return DAITheme.success;
  }
}
