import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/models/compulsive_result.dart';

/// Card showing Phantom Vibration Rate and Social Pressure Index.
class CompulsiveCard extends StatelessWidget {
  final CompulsiveResult result;

  const CompulsiveCard({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Text('📱', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 8),
              Text('Compulsive Behavior',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: DAITheme.textPrimary)),
              const Spacer(),
              _severityBadge(result.compulsiveScore),
            ]),
            const SizedBox(height: 16),

            // Phantom Vibration
            _metricRow(
              icon: Icons.vibration,
              label: 'Phantom Vibrations',
              value:
                  '${(result.phantomVibrationRate * 100).toStringAsFixed(0)}%',
              subtitle:
                  '${result.phantomUnlockCount} of ${result.totalUnlocks} unlocks had no notification',
              color: _phantomColor(result.phantomVibrationRate),
            ),
            const Divider(height: 20, color: DAITheme.textSecondary),

            // Social Pressure Index
            _metricRow(
              icon: Icons.notification_important,
              label: 'Social Pressure Index',
              value:
                  '${(result.socialPressureIndex * 100).toStringAsFixed(0)}%',
              subtitle:
                  'Only ${(result.intentionalUsageRate * 100).toStringAsFixed(0)}% of your screen time was intentional',
              color: _pressureColor(result.socialPressureIndex),
            ),
            const Divider(height: 20, color: DAITheme.textSecondary),

            // Toggle Velocity
            _metricRow(
              icon: Icons.swap_horiz,
              label: 'App Switching Speed',
              value:
                  '${result.toggleVelocity.toStringAsFixed(1)}/min',
              subtitle: 'App switches per minute',
              color: DAITheme.riskColor(
                  result.toggleVelocity * 10),
            ),
            const Divider(height: 20, color: DAITheme.textSecondary),

            // Micro Burst Ratio
            _metricRow(
              icon: Icons.flash_on,
              label: 'Quick Session Rate',
              value:
                  '${(result.microBurstRatio * 100).toStringAsFixed(0)}%',
              subtitle: 'Sessions shorter than 15 seconds',
              color: DAITheme.riskColor(
                  result.microBurstRatio * 100),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricRow({
    required IconData icon,
    required String label,
    required String value,
    required String subtitle,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(label,
                      style: const TextStyle(
                          color: DAITheme.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500)),
                  Text(value,
                      style: TextStyle(
                          color: color,
                          fontSize: 15,
                          fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 2),
              Text(subtitle,
                  style: const TextStyle(
                      color: DAITheme.textSecondary, fontSize: 11)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _severityBadge(double score) {
    final color = _scoreColor(score);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '${score.toStringAsFixed(0)}%',
        style: TextStyle(
            color: color, fontWeight: FontWeight.bold, fontSize: 12),
      ),
    );
  }

  Color _scoreColor(double s) {
    if (s >= 65) return DAITheme.danger;
    if (s >= 35) return DAITheme.warning;
    return DAITheme.success;
  }

  Color _phantomColor(double rate) {
    if (rate >= 0.5) return DAITheme.danger;
    if (rate >= 0.25) return DAITheme.warning;
    return DAITheme.success;
  }

  Color _pressureColor(double rate) {
    if (rate >= 0.6) return DAITheme.danger;
    if (rate >= 0.35) return DAITheme.warning;
    return DAITheme.success;
  }
}
