import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/drift_alert_card.dart';
import '../widgets/emotion_mapping_card.dart';
import '../widgets/future_projection_card.dart';

/// Advanced analytics screen – Drift (Engine 5), Future Projection,
/// Withdrawal tracker, and Emotion mapping.
class AdvancedScreen extends StatelessWidget {
  const AdvancedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<DashboardProvider>(
      builder: (context, p, _) {
        final forecast = p.forecastResult;

        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Advanced Analytics',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: DAITheme.textPrimary,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text(
                  'Drift detection, projections, withdrawal & emotion mapping',
                  style: TextStyle(color: DAITheme.textSecondary)),
              const SizedBox(height: 24),

              // ── Engine 5 – Behavioral Drift ──────────────
              if (p.driftResult != null)
                DriftAlertCard(result: p.driftResult!),
              const SizedBox(height: 12),

              // ── Engine 4 – Future Self Projection ────────
              if (forecast != null)
                FutureProjectionCard(result: forecast),
              const SizedBox(height: 12),

              // ── Emotion Mapping ──────────────────────────
              const EmotionMappingCard(),
              const SizedBox(height: 40),
            ],
          ),
        );
      },
    );
  }
}
