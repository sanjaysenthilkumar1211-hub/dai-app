import 'dart:math';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../theme/neural_theme.dart';

// ═══════════════════════════════════════════════════════════════════════════
// A) Animated DAI Score Counter
// ═══════════════════════════════════════════════════════════════════════════

/// Smoothly counts from 0 → [score] over 900 ms with easeOutCubic.
///
/// Re‑animates only when [score] actually changes (same key trick).
class AnimatedScoreCounter extends StatelessWidget {
  final double score;
  final TextStyle? style;

  const AnimatedScoreCounter({
    super.key,
    required this.score,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(score), // re‑trigger when score changes
      tween: Tween<double>(begin: 0, end: score),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return Text(
          value.toStringAsFixed(1),
          style: style ??
              TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.bold,
                color: NeuralTheme.riskColorFromScore(value),
                shadows: [
                  Shadow(
                    color: NeuralTheme.riskColorFromScore(value)
                        .withValues(alpha: 0.6),
                    blurRadius: 16,
                  ),
                ],
              ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// B) Animated Risk Forecast Graph (fl_chart)
// ═══════════════════════════════════════════════════════════════════════════

/// A glowing line chart that displays [scores] with a subtle looping
/// wave animation.  The chart smoothly fades in when data arrives.
class AnimatedForecastChart extends StatefulWidget {
  final List<double> scores;
  final double? predictedValue;

  const AnimatedForecastChart({
    super.key,
    required this.scores,
    this.predictedValue,
  });

  @override
  State<AnimatedForecastChart> createState() => _AnimatedForecastChartState();
}

class _AnimatedForecastChartState extends State<AnimatedForecastChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveCtrl;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.scores.isEmpty) {
      return const SizedBox(height: 180);
    }

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _waveCtrl,
        builder: (context, _) {
          return SizedBox(
            height: 180,
            child: LineChart(
              _chartData(_waveCtrl.value),
              duration: const Duration(milliseconds: 400),
            ),
          );
        },
      ),
    );
  }

  LineChartData _chartData(double wave) {
    final spots = <FlSpot>[];
    for (int i = 0; i < widget.scores.length; i++) {
      // Subtle sine wave offset for looping motion.
      final offset = sin(wave * 2 * pi + i * 0.5) * 0.6;
      spots.add(FlSpot(i.toDouble(), widget.scores[i] + offset));
    }

    // Append predicted value as last point.
    if (widget.predictedValue != null) {
      final pOffset = sin(wave * 2 * pi + spots.length * 0.5) * 0.6;
      spots.add(FlSpot(
          spots.length.toDouble(), widget.predictedValue! + pOffset));
    }

    final maxY = spots.fold<double>(
            0, (prev, s) => s.y > prev ? s.y : prev) +
        10;

    return LineChartData(
      minY: 0,
      maxY: maxY.clamp(50, 110),
      gridData: const FlGridData(show: false),
      titlesData: const FlTitlesData(show: false),
      borderData: FlBorderData(show: false),
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          curveSmoothness: 0.35,
          color: NeuralTheme.cyan,
          barWidth: 2.5,
          isStrokeCapRound: true,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, _, __, ___) => FlDotCirclePainter(
              radius: 3,
              color: NeuralTheme.cyan,
              strokeWidth: 1,
              strokeColor: NeuralTheme.cyan.withValues(alpha: 0.4),
            ),
          ),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                NeuralTheme.cyan.withValues(alpha: 0.25),
                NeuralTheme.cyan.withValues(alpha: 0.0),
              ],
            ),
          ),
          shadow: Shadow(
            color: NeuralTheme.cyan.withValues(alpha: 0.4),
            blurRadius: 10,
          ),
        ),
      ],
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          getTooltipColor: (spot) => NeuralTheme.surface,
          getTooltipItems: (spots) => spots.map((s) {
            return LineTooltipItem(
              s.y.toStringAsFixed(1),
              const TextStyle(
                color: NeuralTheme.cyan,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// C) App Relationship Graph (simple custom implementation)
// ═══════════════════════════════════════════════════════════════════════════

/// A simple, self‑contained animated graph view.  Nodes float with a
/// sin‑wave idle motion; edges glow proportional to [weight].
/// Tap on a node triggers a scale 1.0 → 1.1 → 1.0 pop animation.
class AnimatedAppGraph extends StatefulWidget {
  final List<AppGraphNode> nodes;
  final List<AppGraphEdge> edges;

  const AnimatedAppGraph({
    super.key,
    required this.nodes,
    required this.edges,
  });

  @override
  State<AnimatedAppGraph> createState() => _AnimatedAppGraphState();
}

/// Minimal node model.
class AppGraphNode {
  final String id;
  final String label;
  double x;
  double y;

  AppGraphNode({
    required this.id,
    required this.label,
    required this.x,
    required this.y,
  });
}

/// Minimal edge model.
class AppGraphEdge {
  final String fromId;
  final String toId;
  final int weight;

  const AppGraphEdge({
    required this.fromId,
    required this.toId,
    required this.weight,
  });
}

class _AnimatedAppGraphState extends State<AnimatedAppGraph>
    with SingleTickerProviderStateMixin {
  late final AnimationController _idleCtrl;
  String? _tappedNodeId;
  double _tapScale = 1.0;

  @override
  void initState() {
    super.initState();
    _idleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat();
  }

  @override
  void dispose() {
    _idleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _idleCtrl,
        builder: (context, _) {
          return CustomPaint(
            painter: _AppGraphPainter(
              nodes: widget.nodes,
              edges: widget.edges,
              time: _idleCtrl.value,
              tappedNodeId: _tappedNodeId,
              tapScale: _tapScale,
            ),
            size: Size.infinite,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTapDown: (details) => _handleTap(details.localPosition),
            ),
          );
        },
      ),
    );
  }

  void _handleTap(Offset pos) {
    for (final node in widget.nodes) {
      final dx = pos.dx - node.x;
      final dy = pos.dy - node.y;
      if (sqrt(dx * dx + dy * dy) < 28) {
        setState(() {
          _tappedNodeId = node.id;
          _tapScale = 1.1;
        });
        Future.delayed(const Duration(milliseconds: 200), () {
          if (mounted) setState(() => _tapScale = 1.0);
        });
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) setState(() => _tappedNodeId = null);
        });
        return;
      }
    }
  }
}

class _AppGraphPainter extends CustomPainter {
  final List<AppGraphNode> nodes;
  final List<AppGraphEdge> edges;
  final double time; // 0‑1
  final String? tappedNodeId;
  final double tapScale;

  _AppGraphPainter({
    required this.nodes,
    required this.edges,
    required this.time,
    this.tappedNodeId,
    this.tapScale = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final edgePaint = Paint()..strokeWidth = 1.5;

    // Draw edges.
    for (final e in edges) {
      final from = nodes.firstWhere((n) => n.id == e.fromId,
          orElse: () => AppGraphNode(id: '', label: '', x: 0, y: 0));
      final to = nodes.firstWhere((n) => n.id == e.toId,
          orElse: () => AppGraphNode(id: '', label: '', x: 0, y: 0));
      if (from.id.isEmpty || to.id.isEmpty) continue;

      final alpha = (e.weight / 20).clamp(0.15, 0.8);
      edgePaint.color = NeuralTheme.cyan.withValues(alpha: alpha);

      final t = time * 2 * pi;
      final fromOffset = Offset(
        from.x + sin(t + from.x) * 3,
        from.y + cos(t + from.y) * 3,
      );
      final toOffset = Offset(
        to.x + sin(t + to.x) * 3,
        to.y + cos(t + to.y) * 3,
      );

      canvas.drawLine(fromOffset, toOffset, edgePaint);
    }

    // Draw nodes.
    final nodePaint = Paint()..style = PaintingStyle.fill;
    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    for (final node in nodes) {
      final t = time * 2 * pi;
      final dx = node.x + sin(t + node.x) * 3;
      final dy = node.y + cos(t + node.y) * 3;

      double scale = 1.0;
      if (tappedNodeId == node.id) scale = tapScale;

      final radius = 18.0 * scale;
      nodePaint.color = NeuralTheme.cyan.withValues(alpha: 0.7);
      canvas.drawCircle(Offset(dx, dy), radius, nodePaint);

      // Outer glow for tapped node.
      if (tappedNodeId == node.id) {
        final glowPaint = Paint()
          ..color = NeuralTheme.cyan.withValues(alpha: 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
        canvas.drawCircle(Offset(dx, dy), radius + 6, glowPaint);
      }

      // Label.
      textPainter.text = TextSpan(
        text: node.label.length > 8
            ? '${node.label.substring(0, 8)}…'
            : node.label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.w500,
        ),
      );
      textPainter.layout(maxWidth: 80);
      textPainter.paint(
        canvas,
        Offset(dx - textPainter.width / 2, dy + radius + 4),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AppGraphPainter old) =>
      old.time != time ||
      old.tappedNodeId != tappedNodeId ||
      old.tapScale != tapScale;
}
