/// A point‑in‑time snapshot of all computed behavioral metrics.
class BehavioralSnapshot {
  final DateTime timestamp;
  final double toggleVelocity;
  final double microBurstRatio;
  final double circadianRisk;
  final double repetitionLoopScore;
  final double trendSlope;
  final double unlockDensity;
  final double daiScore;
  final double cognitiveStrainIndex;
  final double compulsiveLoopScore;

  BehavioralSnapshot({
    required this.timestamp,
    required this.toggleVelocity,
    required this.microBurstRatio,
    required this.circadianRisk,
    required this.repetitionLoopScore,
    required this.trendSlope,
    required this.unlockDensity,
    required this.daiScore,
    required this.cognitiveStrainIndex,
    required this.compulsiveLoopScore,
  });

  Map<String, dynamic> toMap() => {
        'timestamp': timestamp.millisecondsSinceEpoch,
        'toggleVelocity': toggleVelocity,
        'microBurstRatio': microBurstRatio,
        'circadianRisk': circadianRisk,
        'repetitionLoopScore': repetitionLoopScore,
        'trendSlope': trendSlope,
        'unlockDensity': unlockDensity,
        'daiScore': daiScore,
        'cognitiveStrainIndex': cognitiveStrainIndex,
        'compulsiveLoopScore': compulsiveLoopScore,
      };

  factory BehavioralSnapshot.fromMap(Map<dynamic, dynamic> map) {
    return BehavioralSnapshot(
      timestamp:
          DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
      toggleVelocity: (map['toggleVelocity'] as num).toDouble(),
      microBurstRatio: (map['microBurstRatio'] as num).toDouble(),
      circadianRisk: (map['circadianRisk'] as num).toDouble(),
      repetitionLoopScore: (map['repetitionLoopScore'] as num).toDouble(),
      trendSlope: (map['trendSlope'] as num).toDouble(),
      unlockDensity: (map['unlockDensity'] as num).toDouble(),
      daiScore: (map['daiScore'] as num).toDouble(),
      cognitiveStrainIndex: (map['cognitiveStrainIndex'] as num).toDouble(),
      compulsiveLoopScore: (map['compulsiveLoopScore'] as num).toDouble(),
    );
  }
}
