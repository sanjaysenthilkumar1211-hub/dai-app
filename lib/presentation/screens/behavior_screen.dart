import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/behavioral_graph_card.dart';
import '../widgets/compulsive_card.dart';
import '../widgets/cognitive_debt_card.dart';

/// Deep-dive screen for Engine 1 (Compulsive), Engine 2 (Debt), Engine 3 (Graph).
class BehaviorScreen extends StatelessWidget {
  const BehaviorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<DashboardProvider>(
      builder: (context, p, _) {
        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Behavioral Analysis',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: DAITheme.textPrimary,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text(
                  'Compulsive patterns, cognitive debt & app relationships',
                  style: TextStyle(color: DAITheme.textSecondary)),
              const SizedBox(height: 24),

              // ── Engine 1 – Compulsive Behavior ───────────
              if (p.compulsiveResult != null)
                CompulsiveCard(result: p.compulsiveResult!),
              const SizedBox(height: 12),

              // ── Engine 2 – Cognitive Debt Ledger ─────────
              if (p.cognitiveDebtResult != null)
                CognitiveDebtCard(result: p.cognitiveDebtResult!),
              const SizedBox(height: 12),

              // ── Engine 3 – App Relationship Map ──────────
              if (p.graphResult != null)
                BehavioralGraphCard(result: p.graphResult!),

              // Empty state
              if (p.compulsiveResult == null &&
                  p.cognitiveDebtResult == null &&
                  p.graphResult == null)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                        child: Text(
                            'We\'re still building your behavioral profile…\n'
                            'Check back shortly!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: DAITheme.textSecondary))),
                  ),
                ),
              const SizedBox(height: 40),
            ],
          ),
        );
      },
    );
  }
}
