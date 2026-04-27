import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../providers/dashboard_provider.dart';
import '../providers/insights_provider.dart';
import '../widgets/personality_badge.dart';
import '../widgets/risk_trend_chart.dart';

/// Behavioral insights – personality, weekly stats, daily trend.
class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  @override
  void initState() {
    super.initState();
    final provider = context.read<InsightsProvider>();
    Future.microtask(() => provider.loadInsights());
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<DashboardProvider, InsightsProvider>(
      builder: (context, dashboard, insights, _) {
        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Your Weekly Summary',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: DAITheme.textPrimary,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text('See how your phone habits changed this week',
                  style: TextStyle(color: DAITheme.textSecondary)),
              const SizedBox(height: 24),

              // Personality
              if (dashboard.personality != null)
                PersonalityBadge(personality: dashboard.personality!),
              const SizedBox(height: 16),

              // Stats row 1
              Row(children: [
                Expanded(
                    child: _stat('📈', 'Avg Addiction\nScore',
                        insights.weeklyAvgDAI.toStringAsFixed(1),
                        DAITheme.riskColor(insights.weeklyAvgDAI))),
                const SizedBox(width: 12),
                Expanded(
                    child: _stat('🧠', 'Avg Brain\nStrain',
                        insights.weeklyAvgCSI.toStringAsFixed(1),
                        DAITheme.riskColor(insights.weeklyAvgCSI))),
              ]),
              const SizedBox(height: 12),

              // Stats row 2
              Row(children: [
                Expanded(
                    child: _stat('⏰', 'Most Active\nTime',
                        insights.peakRiskTime, DAITheme.warning)),
                const SizedBox(width: 12),
                Expanded(
                    child: _stat(
                        '📊',
                        'Readings\nTaken',
                        '${insights.weeklyHistory.length}',
                        DAITheme.secondary)),
              ]),
              const SizedBox(height: 20),

              // 24h trend
              Text('Last 24 Hours',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: DAITheme.textPrimary)),
              const SizedBox(height: 8),
              RiskTrendChart(snapshots: insights.dailyHistory),
              const SizedBox(height: 40),
            ],
          ),
        );
      },
    );
  }

  Widget _stat(String emoji, String label, String value, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(height: 6),
          Text(value,
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  color: DAITheme.textSecondary, fontSize: 11),
              textAlign: TextAlign.center),
        ]),
      ),
    );
  }
}
