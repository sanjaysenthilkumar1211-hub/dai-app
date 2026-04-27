import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/models/forecast_result.dart';

/// Card showing the Future Self Projection and Withdrawal Tracker.
class FutureProjectionCard extends StatelessWidget {
  final ForecastResult result;

  const FutureProjectionCard({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Text('🔮', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 8),
              Text('Future Self Projection',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: DAITheme.textPrimary)),
            ]),
            const SizedBox(height: 16),

            // Main stat
            Center(
              child: Column(children: [
                Text(
                  '${result.projectedDaysLost.toStringAsFixed(0)}',
                  style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: DAITheme.danger),
                ),
                const Text('days per year lost to screen time',
                    style: TextStyle(
                        color: DAITheme.textSecondary, fontSize: 13)),
              ]),
            ),
            const SizedBox(height: 16),

            // Sub stats
            Row(children: [
              Expanded(
                  child: _miniCard(context, '📱',
                      '${result.avgDailyHours.toStringAsFixed(1)}h',
                      'Daily Avg')),
              const SizedBox(width: 8),
              Expanded(
                  child: _miniCard(context, '📅',
                      '${result.projectedAnnualHours.toStringAsFixed(0)}h',
                      'Annual Total')),
            ]),
            const SizedBox(height: 8),

            // Alternative uses
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: DAITheme.success.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Instead, you could…',
                      style: TextStyle(
                          color: DAITheme.success,
                          fontWeight: FontWeight.bold,
                          fontSize: 13)),
                  const SizedBox(height: 8),
                  _altRow('📚', 'Read ${result.equivalentBooks} books'),
                  _altRow('🚶', 'Take ${result.equivalentWalks} walks'),
                  _altRow('🎓', 'Learn ${result.equivalentSkills} new skills'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniCard(BuildContext ctx, String emoji, String value, String label) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DAITheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
                color: DAITheme.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 18)),
        Text(label,
            style: const TextStyle(
                color: DAITheme.textSecondary, fontSize: 10)),
      ]),
    );
  }

  Widget _altRow(String emoji, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(children: [
        Text(emoji, style: const TextStyle(fontSize: 14)),
        const SizedBox(width: 8),
        Text(text,
            style: const TextStyle(
                color: DAITheme.textPrimary, fontSize: 12)),
      ]),
    );
  }
}
