import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/models/forecast_result.dart';
import '../../data/services/pdf_report_service.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/future_projection_card.dart';
import '../widgets/risk_trend_chart.dart';
import '../widgets/withdrawal_card.dart';

/// 2‑hour risk forecast screen with trajectory & explanation.
class PredictionScreen extends StatelessWidget {
  const PredictionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<DashboardProvider>(
      builder: (context, p, _) {
        final pred = p.predictionResult;

        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Future Forecast',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: DAITheme.textPrimary,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text('See where your phone usage is heading',
                  style: TextStyle(color: DAITheme.textSecondary)),
              const SizedBox(height: 24),

              if (pred == null)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                        child: Text(
                            'We\'re still collecting your usage data…\n'
                            'Check back in a few minutes!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: DAITheme.textSecondary))),
                  ),
                )
              else ...[
                // Current vs Predicted
                Row(children: [
                  Expanded(
                      child: _card(context, 'Right Now',
                          pred.currentRisk, Icons.location_on)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: _card(context, 'In 2 Hours',
                          pred.predictedRisk2Hr, Icons.schedule)),
                ]),
                const SizedBox(height: 16),

                // Trajectory
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(children: [
                      Icon(_trajIcon(pred.riskTrajectory),
                          color: _trajColor(pred.riskTrajectory), size: 32),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  'Direction: ${_trajLabel(pred.riskTrajectory)}',
                                  style: TextStyle(
                                      color: _trajColor(
                                          pred.riskTrajectory),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16)),
                              const SizedBox(height: 4),
                              Text(
                                  'Change speed: '
                                  '${pred.trendDirection > 0 ? '+' : ''}'
                                  '${pred.trendDirection.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                      color: DAITheme.textSecondary,
                                      fontSize: 13)),
                            ]),
                      ),
                    ]),
                  ),
                ),

                const SizedBox(height: 16),

                Text('Recent Scores',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(color: DAITheme.textPrimary)),
                const SizedBox(height: 8),
                RiskTrendChart(
                    snapshots: p.history,
                    predictedValue: pred.predictedRisk2Hr),

                const SizedBox(height: 16),

                // Explanation card
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Text('🔮',
                                style: TextStyle(fontSize: 20)),
                            SizedBox(width: 8),
                            Text('How Does This Work?',
                                style: TextStyle(
                                    color: DAITheme.textPrimary,
                                    fontWeight: FontWeight.bold)),
                          ]),
                          SizedBox(height: 8),
                          Text(
                            '• We look at your recent phone usage patterns\n'
                            '• Then we predict how your score will change in 2 hours\n'
                            '• We consider how fast you switch apps, late night use & habits\n'
                            '• The more you use the app, the more accurate it gets',
                            style: TextStyle(
                                color: DAITheme.textSecondary,
                                fontSize: 13,
                                height: 1.6),
                          ),
                        ]),
                  ),
                ),

                const SizedBox(height: 16),

                // ── Future Self Projection ──────────────────
                FutureProjectionCard(result: pred),
                const SizedBox(height: 16),

                // ── Withdrawal Tracker ──────────────────────
                WithdrawalCard(result: pred),
                const SizedBox(height: 16),

                // Download PDF Report button
                SizedBox(
                  width: double.infinity,
                  child: _DownloadReportButton(provider: p),
                ),
              ],

              const SizedBox(height: 40),
            ],
          ),
        );
      },
    );
  }

  Widget _card(
      BuildContext ctx, String label, double value, IconData icon) {
    final clamped = value.clamp(0.0, 100.0);
    final color = DAITheme.riskColor(clamped);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(clamped.toStringAsFixed(1),
              style: TextStyle(
                  fontSize: 32, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(
                  color: DAITheme.textSecondary, fontSize: 12)),
        ]),
      ),
    );
  }

  IconData _trajIcon(String t) {
    switch (t) {
      case 'Rising':
        return Icons.trending_up;
      case 'Declining':
        return Icons.trending_down;
      default:
        return Icons.trending_flat;
    }
  }

  String _trajLabel(String t) {
    switch (t) {
      case 'Rising':
        return 'Going Up ↑';
      case 'Declining':
        return 'Going Down ↓';
      default:
        return 'Staying Steady →';
    }
  }

  Color _trajColor(String t) {
    switch (t) {
      case 'Rising':
        return DAITheme.danger;
      case 'Declining':
        return DAITheme.success;
      default:
        return DAITheme.secondary;
    }
  }
}

/// Animated download‑report button with loading state.
class _DownloadReportButton extends StatefulWidget {
  final DashboardProvider provider;
  const _DownloadReportButton({required this.provider});

  @override
  State<_DownloadReportButton> createState() => _DownloadReportButtonState();
}

class _DownloadReportButtonState extends State<_DownloadReportButton> {
  bool _generating = false;

  Future<void> _generate() async {
    final p = widget.provider;
    if (p.predictionResult == null) return;

    setState(() => _generating = true);
    try {
      await PdfReportService.generateAndShare(
        prediction: p.predictionResult!.toPredictionResult(),
        daiResult: p.daiResult,
        cognitiveResult: p.cognitiveResult,
        personality: p.personality,
        history: p.history,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to generate PDF: $e'),
            backgroundColor: DAITheme.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: _generating ? null : _generate,
      style: ElevatedButton.styleFrom(
        backgroundColor: DAITheme.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 3,
      ),
      icon: _generating
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: Colors.white))
          : const Icon(Icons.picture_as_pdf, size: 20),
      label: Text(
        _generating ? 'Generating Report…' : 'Download Usage Report (PDF)',
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
      ),
    );
  }
}
