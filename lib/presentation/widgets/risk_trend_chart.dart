import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/models/behavioral_snapshot.dart';

/// Line chart showing DAI & CSI trends plus optional predicted value.
class RiskTrendChart extends StatelessWidget {
  final List<BehavioralSnapshot> snapshots;
  final double? predictedValue;

  const RiskTrendChart({
    super.key,
    required this.snapshots,
    this.predictedValue,
  });

  @override
  Widget build(BuildContext context) {
    if (snapshots.isEmpty) {
      return const Card(
        child: SizedBox(
          height: 200,
          child: Center(
            child: Text('No trend data yet',
                style: TextStyle(color: DAITheme.textSecondary)),
          ),
        ),
      );
    }

    final daiSpots = <FlSpot>[];
    final csiSpots = <FlSpot>[];

    for (int i = 0; i < snapshots.length; i++) {
      daiSpots.add(FlSpot(
          i.toDouble(), snapshots[i].daiScore.clamp(0.0, 100.0)));
      csiSpots.add(FlSpot(
          i.toDouble(), snapshots[i].cognitiveStrainIndex.clamp(0.0, 100.0)));
    }

    if (predictedValue != null) {
      daiSpots.add(FlSpot(
        snapshots.length.toDouble() + 1,
        predictedValue!.clamp(0.0, 100.0),
      ));
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Text('📈', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Text('Your Usage Over Time',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: DAITheme.textPrimary)),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              _legendDot(DAITheme.primary, 'Addiction'),
              const SizedBox(width: 16),
              _legendDot(DAITheme.secondary, 'Brain Strain'),
              if (predictedValue != null) ...[
                const SizedBox(width: 16),
                _legendDot(DAITheme.warning, 'Predicted'),
              ],
            ]),
            const SizedBox(height: 12),
            SizedBox(
              height: 180,
              child: LineChart(
                LineChartData(
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipItems: (touchedSpots) {
                        return touchedSpots.map((spot) {
                          return LineTooltipItem(
                            '${spot.y.clamp(0, 100).toStringAsFixed(0)}%',
                            TextStyle(
                              color: spot.bar.color ?? DAITheme.textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          );
                        }).toList();
                      },
                    ),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 25,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color:
                          DAITheme.textSecondary.withValues(alpha: 0.1),
                      strokeWidth: 1,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 35,
                        interval: 25,
                        getTitlesWidget: (value, _) => Text(
                          value.toInt().toString(),
                          style: const TextStyle(
                              color: DAITheme.textSecondary, fontSize: 10),
                        ),
                      ),
                    ),
                    bottomTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: false),
                  minY: 0,
                  maxY: 100,
                  lineBarsData: [
                    _line(daiSpots, DAITheme.primary),
                    _line(csiSpots, DAITheme.secondary),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  LineChartBarData _line(List<FlSpot> spots, Color color) {
    return LineChartBarData(
      spots: spots,
      isCurved: true,
      color: color,
      barWidth: 2.5,
      dotData: const FlDotData(show: false),
      belowBarData: BarAreaData(
        show: true,
        color: color.withValues(alpha: 0.1),
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 4),
      Text(label,
          style:
              const TextStyle(color: DAITheme.textSecondary, fontSize: 11)),
    ]);
  }
}
