import '../../core/constants.dart';
import '../../data/models/behavioral_graph_result.dart';
import '../../data/models/usage_event.dart';

/// Engine 3 – Behavioral Graph Engine.
///
/// Builds a weighted directed graph of app transitions:
/// - Detects app sequences
/// - Builds weighted adjacency map
/// - Identifies top spiral chains and gateway app
class BehavioralGraphEngine {
  BehavioralGraphResult compute({
    required List<UsageEvent> events,
    required Map<String, String> appNames,
  }) {
    if (events.length < 2) return BehavioralGraphResult.empty();

    final sorted = List<UsageEvent>.from(events)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    // ── Build adjacency map ───────────────────────────────────
    final adjacencyMap = <String, Map<String, int>>{};
    final outDegree = <String, int>{}; // total outgoing transitions

    for (int i = 0; i < sorted.length - 1; i++) {
      final from = sorted[i].packageName;
      final to = sorted[i + 1].packageName;
      if (from == to) continue; // skip self-loops

      // Only count transitions within 5 minutes
      final gap = (sorted[i + 1].timestamp - sorted[i].timestamp) / 1000.0;
      if (gap > 300) continue;

      adjacencyMap.putIfAbsent(from, () => {});
      adjacencyMap[from]![to] = (adjacencyMap[from]![to] ?? 0) + 1;
      outDegree[from] = (outDegree[from] ?? 0) + 1;
    }

    // ── Build edges list ──────────────────────────────────────
    final edges = <AppEdge>[];
    int totalTransitions = 0;

    adjacencyMap.forEach((from, targets) {
      targets.forEach((to, weight) {
        if (weight >= DAIConstants.minEdgeWeight) {
          edges.add(AppEdge(
            fromApp: from,
            toApp: to,
            weight: weight,
            fromLabel: appNames[from] ?? _fallbackName(from),
            toLabel: appNames[to] ?? _fallbackName(to),
          ));
          totalTransitions += weight;
        }
      });
    });

    // Sort edges by weight for display
    edges.sort((a, b) => b.weight.compareTo(a.weight));

    // ── Detect spiral chains ──────────────────────────────────
    final spiralChains = _detectSpiralChains(adjacencyMap, appNames);

    // ── Identify gateway app ──────────────────────────────────
    String? gatewayApp;
    String? gatewayAppLabel;
    if (outDegree.isNotEmpty) {
      final sorted2 = outDegree.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      gatewayApp = sorted2.first.key;
      gatewayAppLabel = appNames[gatewayApp] ?? _fallbackName(gatewayApp);
    }

    final uniqueApps = <String>{};
    for (final e in sorted) {
      uniqueApps.add(e.packageName);
    }

    return BehavioralGraphResult(
      edges: edges,
      spiralChains: spiralChains,
      gatewayApp: gatewayApp,
      gatewayAppLabel: gatewayAppLabel,
      uniqueApps: uniqueApps.length,
      totalTransitions: totalTransitions,
      adjacencyMap: adjacencyMap,
    );
  }

  /// Detect the strongest spiral chains using DFS on the adjacency graph.
  List<SpiralChain> _detectSpiralChains(
    Map<String, Map<String, int>> adjacencyMap,
    Map<String, String> appNames,
  ) {
    final chains = <SpiralChain>[];

    // Find top 2-app and 3-app chains by total weight
    adjacencyMap.forEach((from, targets) {
      targets.forEach((to, w1) {
        // 2-app chain: from → to (→ from check)
        final backWeight = adjacencyMap[to]?[from] ?? 0;
        if (w1 >= 2 && backWeight >= 2) {
          chains.add(SpiralChain(
            appSequence: [from, to],
            appLabels: [
              appNames[from] ?? _fallbackName(from),
              appNames[to] ?? _fallbackName(to),
            ],
            totalTransitions: w1 + backWeight,
            intensity: (w1 + backWeight) / 2.0,
          ));
        }

        // 3-app chain: from → to → next (→ from check)
        if (adjacencyMap.containsKey(to)) {
          adjacencyMap[to]!.forEach((next, w2) {
            if (next == from || next == to) return;
            final returnWeight = adjacencyMap[next]?[from] ?? 0;
            if (w1 >= 2 && w2 >= 2) {
              chains.add(SpiralChain(
                appSequence: [from, to, next],
                appLabels: [
                  appNames[from] ?? _fallbackName(from),
                  appNames[to] ?? _fallbackName(to),
                  appNames[next] ?? _fallbackName(next),
                ],
                totalTransitions: w1 + w2 + returnWeight,
                intensity: (w1 + w2 + returnWeight) / 3.0,
              ));
            }
          });
        }
      });
    });

    // Deduplicate by sorted sequence
    final seen = <String>{};
    final unique = <SpiralChain>[];
    for (final chain in chains) {
      final key =
          (List<String>.from(chain.appSequence)..sort()).join('|');
      if (!seen.contains(key)) {
        seen.add(key);
        unique.add(chain);
      }
    }

    unique.sort((a, b) => b.totalTransitions.compareTo(a.totalTransitions));
    return unique.take(5).toList();
  }

  static String _fallbackName(String pkg) {
    if (pkg.isEmpty) return 'Unknown';
    final last = pkg.split('.').last;
    return last[0].toUpperCase() + last.substring(1);
  }
}
