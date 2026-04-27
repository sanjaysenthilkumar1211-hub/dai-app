/// A behavioral fingerprint vector for drift detection.
class BehavioralFingerprint {
  final DateTime weekStart;
  final double avgToggleVelocity;
  final double avgMicroBurstRatio;
  final double avgCircadianRisk;
  final double avgSessionLength;
  final double avgUnlockDensity;
  final double avgLoopScore;
  final double avgDaiScore;

  BehavioralFingerprint({
    required this.weekStart,
    required this.avgToggleVelocity,
    required this.avgMicroBurstRatio,
    required this.avgCircadianRisk,
    required this.avgSessionLength,
    required this.avgUnlockDensity,
    required this.avgLoopScore,
    required this.avgDaiScore,
  });

  /// Convert to a normalized vector for cosine similarity.
  List<double> toVector() => [
        avgToggleVelocity,
        avgMicroBurstRatio,
        avgCircadianRisk,
        avgSessionLength,
        avgUnlockDensity,
        avgLoopScore,
        avgDaiScore / 100.0,
      ];

  Map<String, dynamic> toMap() => {
        'weekStart': weekStart.millisecondsSinceEpoch,
        'avgToggleVelocity': avgToggleVelocity,
        'avgMicroBurstRatio': avgMicroBurstRatio,
        'avgCircadianRisk': avgCircadianRisk,
        'avgSessionLength': avgSessionLength,
        'avgUnlockDensity': avgUnlockDensity,
        'avgLoopScore': avgLoopScore,
        'avgDaiScore': avgDaiScore,
      };

  factory BehavioralFingerprint.fromMap(Map<dynamic, dynamic> map) {
    return BehavioralFingerprint(
      weekStart:
          DateTime.fromMillisecondsSinceEpoch(map['weekStart'] as int),
      avgToggleVelocity:
          (map['avgToggleVelocity'] as num?)?.toDouble() ?? 0,
      avgMicroBurstRatio:
          (map['avgMicroBurstRatio'] as num?)?.toDouble() ?? 0,
      avgCircadianRisk:
          (map['avgCircadianRisk'] as num?)?.toDouble() ?? 0,
      avgSessionLength:
          (map['avgSessionLength'] as num?)?.toDouble() ?? 0,
      avgUnlockDensity:
          (map['avgUnlockDensity'] as num?)?.toDouble() ?? 0,
      avgLoopScore: (map['avgLoopScore'] as num?)?.toDouble() ?? 0,
      avgDaiScore: (map['avgDaiScore'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// Output of Engine 5 – Behavioral Drift Detection.
class DriftResult {
  /// Current week's fingerprint.
  final BehavioralFingerprint? currentFingerprint;

  /// Baseline fingerprint (averaged over past weeks).
  final BehavioralFingerprint? baselineFingerprint;

  /// Cosine similarity between current and baseline (0 = opposite, 1 = identical).
  final double cosineSimilarity;

  /// Drift deviation percentage (0 = no drift, 100 = total drift).
  final double driftPercentage;

  /// Whether drift exceeds the alert threshold.
  final bool isDriftAlert;

  /// Human-readable drift description.
  final String driftLabel;

  /// Which dimensions changed most.
  final Map<String, double> dimensionChanges;

  /// Historical drift values for trend.
  final List<double> driftHistory;

  DriftResult({
    this.currentFingerprint,
    this.baselineFingerprint,
    required this.cosineSimilarity,
    required this.driftPercentage,
    required this.isDriftAlert,
    required this.driftLabel,
    required this.dimensionChanges,
    required this.driftHistory,
  });

  static DriftResult empty() => DriftResult(
        cosineSimilarity: 1.0,
        driftPercentage: 0,
        isDriftAlert: false,
        driftLabel: 'Insufficient Data',
        dimensionChanges: {},
        driftHistory: [],
      );

  static String classifyDrift(double driftPct) {
    if (driftPct >= 40) return 'Major Shift Detected';
    if (driftPct >= 25) return 'Significant Change';
    if (driftPct >= 15) return 'Mild Drift';
    if (driftPct >= 5) return 'Slight Variation';
    return 'Stable Pattern';
  }
}
