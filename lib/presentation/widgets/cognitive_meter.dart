import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/models/cognitive_result.dart';

/// Visual bar‑chart widget for the Cognitive Strain Index.
class CognitiveMeter extends StatelessWidget {
  final CognitiveResult result;

  const CognitiveMeter({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final color = _stateColor(result.strainIndex);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('🧠', style: TextStyle(fontSize: 24)),
                const SizedBox(width: 8),
                Text(
                  'Brain Health',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: DAITheme.textPrimary),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    result.stateLabel,
                    style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                        fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _bar('Mental Tiredness', result.mentalFatigue, DAITheme.danger),
            const SizedBox(height: 8),
            _bar('Focus Scatter', result.attentionFragmentation,
                DAITheme.warning),
            const SizedBox(height: 8),
            _bar('Late Night Use', result.nightDrift, DAITheme.secondary),
            const SizedBox(height: 12),
            Center(
              child: Text(
                'Brain Strain: ${result.strainIndex.toStringAsFixed(1)}',
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.bold, color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bar(String label, double value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: const TextStyle(
                    color: DAITheme.textSecondary, fontSize: 12)),
            Text('${(value * 100).toStringAsFixed(0)}%',
                style: TextStyle(
                    color: color, fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: value.clamp(0.0, 1.0),
          backgroundColor: color.withValues(alpha: 0.15),
          valueColor: AlwaysStoppedAnimation(color),
          minHeight: 6,
          borderRadius: BorderRadius.circular(3),
        ),
      ],
    );
  }

  Color _stateColor(double csi) {
    if (csi >= 75) return DAITheme.danger;
    if (csi >= 50) return DAITheme.warning;
    if (csi >= 25) return DAITheme.secondary;
    return DAITheme.success;
  }
}
