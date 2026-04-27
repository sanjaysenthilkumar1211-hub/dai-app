/// A weighted directed edge in the app relationship graph.
class AppEdge {
  final String fromApp;
  final String toApp;
  final int weight;
  final String fromLabel;
  final String toLabel;

  AppEdge({
    required this.fromApp,
    required this.toApp,
    required this.weight,
    required this.fromLabel,
    required this.toLabel,
  });

  Map<String, dynamic> toMap() => {
        'fromApp': fromApp,
        'toApp': toApp,
        'weight': weight,
        'fromLabel': fromLabel,
        'toLabel': toLabel,
      };
}

/// A detected spiral chain (sequence of apps forming a loop).
class SpiralChain {
  final List<String> appSequence;
  final List<String> appLabels;
  final int totalTransitions;
  final double intensity;

  SpiralChain({
    required this.appSequence,
    required this.appLabels,
    required this.totalTransitions,
    required this.intensity,
  });

  String get description =>
      appLabels.join(' → ') + ' (${totalTransitions}x)';
}

/// Output of Engine 3 – Behavioral Graph Engine.
class BehavioralGraphResult {
  /// All weighted edges in the app transition graph.
  final List<AppEdge> edges;

  /// Top spiral chains detected.
  final List<SpiralChain> spiralChains;

  /// The single app that most often starts usage chains (gateway app).
  final String? gatewayApp;
  final String? gatewayAppLabel;

  /// Total unique apps in the graph.
  final int uniqueApps;

  /// Total transitions recorded.
  final int totalTransitions;

  /// Adjacency map: packageName → {targetPackage: weight}.
  final Map<String, Map<String, int>> adjacencyMap;

  BehavioralGraphResult({
    required this.edges,
    required this.spiralChains,
    this.gatewayApp,
    this.gatewayAppLabel,
    required this.uniqueApps,
    required this.totalTransitions,
    required this.adjacencyMap,
  });

  static BehavioralGraphResult empty() => BehavioralGraphResult(
        edges: [],
        spiralChains: [],
        uniqueApps: 0,
        totalTransitions: 0,
        adjacencyMap: {},
      );
}
