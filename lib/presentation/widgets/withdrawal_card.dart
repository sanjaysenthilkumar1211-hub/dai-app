import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/models/forecast_result.dart';

/// Card showing the phone-free withdrawal / streak tracker.
class WithdrawalCard extends StatelessWidget {
  final ForecastResult result;

  const WithdrawalCard({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final inStreak = result.isInStreak;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(
                inStreak ? Icons.phone_disabled : Icons.phone_android,
                color: inStreak ? DAITheme.success : DAITheme.textSecondary,
              ),
              const SizedBox(width: 8),
              Text('Withdrawal Tracker',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: DAITheme.textPrimary)),
              const Spacer(),
              if (inStreak)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: DAITheme.success.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('PHONE-FREE',
                      style: TextStyle(
                          color: DAITheme.success,
                          fontSize: 10,
                          fontWeight: FontWeight.bold)),
                ),
            ]),
            const SizedBox(height: 16),

            // Current streak
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: (inStreak ? DAITheme.success : DAITheme.primary)
                    .withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Current Streak',
                        style: TextStyle(
                            color: DAITheme.textSecondary, fontSize: 11)),
                    Text(_mintues(result.currentStreakMinutes),
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: inStreak
                                ? DAITheme.success
                                : DAITheme.textPrimary)),
                  ],
                ),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Longest',
                        style: TextStyle(
                            color: DAITheme.textSecondary, fontSize: 11)),
                    Text(_mintues(result.longestStreakMinutes),
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w600)),
                  ],
                ),
              ]),
            ),
            const SizedBox(height: 12),

            // Average
            Row(children: [
              const Text('Average phone-free gap: ',
                  style: TextStyle(
                      color: DAITheme.textSecondary, fontSize: 12)),
              Text(_mintues(result.avgStreakMinutes),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 12)),
            ]),
            const SizedBox(height: 12),

            // Streak history mini bars
            if (result.streakHistory.isNotEmpty) ...[
              const Text('Recent gaps',
                  style: TextStyle(
                      color: DAITheme.textSecondary, fontSize: 11)),
              const SizedBox(height: 6),
              SizedBox(
                height: 32,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: result.streakHistory
                      .take(20)
                      .map((m) => _streakBar(m, result.longestStreakMinutes))
                      .toList(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _streakBar(double minutes, double longest) {
    final frac = longest > 0 ? (minutes / longest).clamp(0.05, 1.0) : 0.1;
    final color = minutes >= 30
        ? DAITheme.success
        : minutes >= 10
            ? DAITheme.warning
            : DAITheme.danger;
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 1),
        height: 32 * frac,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.7),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
        ),
      ),
    );
  }

  String _mintues(double m) {
    if (m >= 60) return '${(m / 60).toStringAsFixed(1)}h';
    return '${m.toStringAsFixed(0)}m';
  }
}
