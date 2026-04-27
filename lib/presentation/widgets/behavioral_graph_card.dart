import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/models/behavioral_graph_result.dart';

/// Interactive visualization of the app relationship graph.
class BehavioralGraphCard extends StatelessWidget {
  final BehavioralGraphResult result;

  const BehavioralGraphCard({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    if (result.edges.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            const Text('🕸️', style: TextStyle(fontSize: 24)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('App Relationship Map',
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(color: DAITheme.textSecondary)),
                  const Text('Not enough data yet — keep using apps!',
                      style: TextStyle(
                          color: DAITheme.textSecondary, fontSize: 12)),
                ],
              ),
            ),
          ]),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Text('🕸️', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 8),
              Text('App Flow Map',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: DAITheme.textPrimary)),
              const Spacer(),
              Text('${result.uniqueApps} apps • ${result.totalTransitions} transitions',
                  style: const TextStyle(
                      color: DAITheme.textSecondary, fontSize: 11)),
            ]),

            if (result.gatewayAppLabel != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: DAITheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(children: [
                  const Icon(Icons.login, color: DAITheme.primary, size: 18),
                  const SizedBox(width: 8),
                  Text('Gateway App: ',
                      style: TextStyle(
                          color: DAITheme.textSecondary, fontSize: 12)),
                  Text(result.gatewayAppLabel!,
                      style: const TextStyle(
                          color: DAITheme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 13)),
                ]),
              ),
            ],

            // Top transitions
            const SizedBox(height: 16),
            const Text('Top Transitions',
                style: TextStyle(
                    color: DAITheme.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            ...result.edges.take(5).map((edge) => _edgeRow(edge)),

            // Spiral chains
            if (result.spiralChains.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('🌀 Detected Spirals',
                  style: TextStyle(
                      color: DAITheme.warning,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              ...result.spiralChains.take(3).map((chain) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: DAITheme.warning.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: DAITheme.warning.withValues(alpha: 0.2)),
                      ),
                      child: Row(children: [
                        const Icon(Icons.loop,
                            color: DAITheme.warning, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(chain.description,
                              style: const TextStyle(
                                  color: DAITheme.textPrimary,
                                  fontSize: 13)),
                        ),
                      ]),
                    ),
                  )),
            ],

            // Visual graph representation
            const SizedBox(height: 16),
            _buildMiniGraph(),
          ],
        ),
      ),
    );
  }

  Widget _edgeRow(AppEdge edge) {
    final maxWeight = result.edges.first.weight;
    final ratio = edge.weight / maxWeight;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              '${edge.fromLabel} → ${edge.toLabel}',
              style: const TextStyle(
                  color: DAITheme.textPrimary, fontSize: 12),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0),
              backgroundColor: DAITheme.primary.withValues(alpha: 0.1),
              valueColor: const AlwaysStoppedAnimation(DAITheme.primary),
              minHeight: 5,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 35,
            child: Text('${edge.weight}x',
                style: const TextStyle(
                    color: DAITheme.secondary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12),
                textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }

  /// Mini node-graph visualization.
  Widget _buildMiniGraph() {
    // Get top nodes
    final nodes = <String>{};
    for (final edge in result.edges.take(6)) {
      nodes.add(edge.fromLabel);
      nodes.add(edge.toLabel);
    }
    final nodeList = nodes.take(6).toList();

    return SizedBox(
      height: 120,
      child: CustomPaint(
        painter: _MiniGraphPainter(
          nodes: nodeList,
          edges: result.edges.take(6).toList(),
        ),
        size: const Size(double.infinity, 120),
      ),
    );
  }
}

class _MiniGraphPainter extends CustomPainter {
  final List<String> nodes;
  final List<AppEdge> edges;

  _MiniGraphPainter({required this.nodes, required this.edges});

  @override
  void paint(Canvas canvas, Size size) {
    if (nodes.isEmpty) return;

    // Position nodes in a circle
    final centerX = size.width / 2;
    final centerY = size.height / 2;
    final radius = size.height * 0.35;

    final positions = <String, Offset>{};
    for (int i = 0; i < nodes.length; i++) {
      final angle = (i / nodes.length) * 2 * 3.14159 - 1.5708;
      positions[nodes[i]] = Offset(
        centerX + radius * 1.5 * (i % 2 == 0 ? 0.8 : 1.2) *
            (angle.abs() < 1.6 ? 1 : 0.7) *
            (i < nodes.length / 2 ? -1 : 1) +
            (i * 20 - nodes.length * 10).toDouble(),
        centerY + radius * (i % 3 == 0 ? -0.8 : i % 3 == 1 ? 0 : 0.8),
      );
    }

    // Draw edges
    final edgePaint = Paint()
      ..color = DAITheme.primary.withValues(alpha: 0.3)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    for (final edge in edges) {
      final from = positions[edge.fromLabel];
      final to = positions[edge.toLabel];
      if (from != null && to != null) {
        canvas.drawLine(from, to, edgePaint);
      }
    }

    // Draw nodes
    final nodePaint = Paint()
      ..color = DAITheme.primary
      ..style = PaintingStyle.fill;

    final textStyle = const TextStyle(
      color: DAITheme.textPrimary,
      fontSize: 9,
      fontWeight: FontWeight.w500,
    );

    for (final entry in positions.entries) {
      canvas.drawCircle(entry.value, 6, nodePaint);

      final textSpan = TextSpan(text: entry.key, style: textStyle);
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 80);
      textPainter.paint(
        canvas,
        entry.value + Offset(-textPainter.width / 2, 10),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
