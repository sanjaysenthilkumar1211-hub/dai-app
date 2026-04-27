import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../animations/graph_animations.dart';
import '../../animations/orb_animation.dart';
import '../../avatar3d/brain_character.dart';
import '../../core/theme.dart';
import '../../emotion/emotion_input.dart';
import '../../providers/avatar_provider.dart';
import '../../providers/behavior_visual_state.dart';
import '../../theme/neural_theme.dart';
import '../providers/dashboard_provider.dart';
import '../providers/theme_provider.dart';
import '../widgets/cognitive_meter.dart';
import '../widgets/compulsive_card.dart';
import '../widgets/cognitive_debt_card.dart';
import '../widgets/intervention_card.dart';
import '../widgets/loop_alert_card.dart';
import '../widgets/risk_trend_chart.dart';
import '../widgets/top_apps_list.dart';

/// Main dashboard – DAI gauge, cognitive meter, trend, loops, top apps.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    final provider = context.read<DashboardProvider>();
    Future.microtask(() => provider.refresh());
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<DashboardProvider>(
      builder: (context, p, _) {
        // ── Bridge to BehaviorVisualState for neural animations ──
        if (p.daiResult != null) {
          final bvs = context.read<BehaviorVisualState>();
          final avatarProv = context.read<AvatarProvider>();
          // Schedule update after frame to avoid setState-during-build.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            bvs.updateFromEngines(
              dai: p.daiResult,
              cogDebt: p.cognitiveDebtResult,
              drift: p.driftResult,
              forecast: p.forecastResult,
            );
            // Feed DAI + Strain into the Fusion Engine via AvatarProvider.
            avatarProv.updateFromEngines(
              daiScore: p.daiResult!.score,
              strainIndex: p.cognitiveResult?.strainIndex ?? 0,
            );
          });
        }

        if (p.isLoading && p.daiResult == null) {
          return const Center(
              child: CircularProgressIndicator(color: DAITheme.primary));
        }

        if (p.error != null && p.daiResult == null) {
          return Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.error_outline,
                  size: 48, color: DAITheme.danger),
              const SizedBox(height: 16),
              Text(p.error!,
                  style: const TextStyle(color: DAITheme.textSecondary)),
              const SizedBox(height: 16),
              ElevatedButton(
                  onPressed: p.refresh, child: const Text('Retry')),
            ]),
          );
        }

        final dai = p.daiResult;
        final cog = p.cognitiveResult;

        return RefreshIndicator(
          onRefresh: p.refresh,
          color: DAITheme.primary,
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // ── Header ──────────────────────────────────
                Row(children: [
                  const Text('⚡', style: TextStyle(fontSize: 28)),
                  const SizedBox(width: 8),
                  Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Digital Wellness',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                    color: DAITheme.textPrimary,
                                    fontWeight: FontWeight.bold)),
                        const Text('Your Phone Usage Health Monitor',
                            style: TextStyle(
                                color: DAITheme.textSecondary,
                                fontSize: 12)),
                      ]),
                  const Spacer(),
                  // ── Theme toggle ─────────────────────────
                  Consumer<ThemeProvider>(
                    builder: (context, theme, _) {
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            theme.isDarkMode
                                ? Icons.dark_mode
                                : Icons.light_mode,
                            color: theme.isDarkMode
                                ? DAITheme.secondary
                                : DAITheme.warning,
                            size: 20,
                          ),
                          const SizedBox(width: 4),
                          Switch(
                            value: theme.isDarkMode,
                            onChanged: (_) => theme.toggleTheme(),
                            activeColor: DAITheme.primary,
                            activeTrackColor:
                                DAITheme.primary.withValues(alpha: 0.4),
                          ),
                        ],
                      );
                    },
                  ),
                  if (p.isLoading)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: DAITheme.primary),
                    ),
                ]),

                const SizedBox(height: 24),

                // ── 3D Brain Character (Rive / Procedural) ─────
                if (dai != null)
                  const Center(
                    child: BrainCharacter(size: 240),
                  ),
                const SizedBox(height: 4),

                // ── Neural Orb (Layer 2) ────────────────────────
                if (dai != null)
                  Consumer<BehaviorVisualState>(
                    builder: (context, bvs, _) {
                      return Center(
                        child: Column(
                          children: [
                            NeuralOrb(
                              riskLevel: bvs.riskLevel,
                              riskIntensity: bvs.riskIntensity,
                              daiScore: bvs.daiScore,
                              size: 140,
                            ),
                            const SizedBox(height: 6),
                            AnimatedScoreCounter(
                              score: bvs.daiScore,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: NeuralTheme.riskColorFromScore(
                                    bvs.daiScore),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 8),
                if (dai != null)
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        color: DAITheme.riskColor(dai.score)
                            .withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        dai.riskLevel.name.toUpperCase(),
                        style: TextStyle(
                          color: DAITheme.riskColor(dai.score),
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ),

                const SizedBox(height: 16),

                // ── Emotion Selector ─────────────────────────
                const EmotionInput(),
                const SizedBox(height: 16),

                // ── Fusion Score Badge ───────────────────────
                Consumer<AvatarProvider>(
                  builder: (context, ap, _) {
                    return Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: ap.avatarState.glowColor
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: ap.avatarState.glowColor
                                .withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.psychology_rounded,
                                size: 16,
                                color: ap.avatarState.glowColor),
                            const SizedBox(width: 6),
                            Text(
                              'Fusion ${ap.fusionScore.toStringAsFixed(1)}',
                              style: TextStyle(
                                color: ap.avatarState.glowColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),

                // ── Intervention ─────────────────────────────
                if (p.intervention != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child:
                        InterventionCard(intervention: p.intervention!),
                  ),

                // ── Cognitive Meter ──────────────────────────
                if (cog != null) CognitiveMeter(result: cog),
                const SizedBox(height: 12),

                // ── Risk Trend ───────────────────────────────
                RiskTrendChart(
                  snapshots: p.history,
                  predictedValue: p.predictionResult?.predictedRisk2Hr,
                ),
                const SizedBox(height: 12),

                // ── Loop Alert ───────────────────────────────
                LoopAlertCard(loops: p.loops, loopScore: p.loopScore),
                const SizedBox(height: 12),

                // ── Compulsive Behavior (Engine 1) ───────────
                if (p.compulsiveResult != null)
                  CompulsiveCard(result: p.compulsiveResult!),
                if (p.compulsiveResult != null)
                  const SizedBox(height: 12),

                // ── Cognitive Debt (Engine 2) ────────────────
                if (p.cognitiveDebtResult != null)
                  CognitiveDebtCard(result: p.cognitiveDebtResult!),
                if (p.cognitiveDebtResult != null)
                  const SizedBox(height: 12),

                // ── Top Apps ─────────────────────────────────
                if (dai != null) TopAppsList(apps: dai.topApps),
                const SizedBox(height: 12),

                // ── Feature Breakdown ────────────────────────
                if (dai != null) _featureBreakdown(dai.featureBreakdown, dai.unlockCount),
                const SizedBox(height: 40),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _featureBreakdown(Map<String, double> features, int unlockCount) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Text('📊', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Text('What\u2019s Affecting Your Score',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: DAITheme.textPrimary)),
            ]),
            const SizedBox(height: 12),
            ...features.entries.map((e) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(e.key,
                                style: const TextStyle(
                                    color: DAITheme.textSecondary,
                                    fontSize: 12)),
                            Text('${e.value.toStringAsFixed(0)}%',
                                style: TextStyle(
                                    color: DAITheme.riskColor(e.value),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12)),
                          ]),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: (e.value / 100).clamp(0.0, 1.0),
                        backgroundColor: DAITheme.riskColor(e.value)
                            .withValues(alpha: 0.1),
                        valueColor: AlwaysStoppedAnimation(
                            DAITheme.riskColor(e.value)),
                        minHeight: 5,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ],
                  ),
                )),
            // Phone Unlocks as a count
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.lock_open_rounded,
                          color: DAITheme.textSecondary, size: 14),
                      SizedBox(width: 4),
                      Text('Phone Unlocks',
                          style: TextStyle(
                              color: DAITheme.textSecondary, fontSize: 12)),
                    ],
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: DAITheme.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$unlockCount unlocks',
                      style: const TextStyle(
                        color: DAITheme.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
