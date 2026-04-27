import 'dart:math' as math;

import '../../core/constants.dart';
import '../../data/models/behavioral_snapshot.dart';
import '../../data/models/drift_result.dart';

/// Engine 5 – Behavioral Drift Detection Engine.
///
/// Computes weekly behavioral fingerprints and detects significant
/// deviations using cosine similarity.
class BehavioralDriftEngine {
  final List<BehavioralFingerprint> _baselineFingerprints = [];
  final List<double> _driftHistory = [];

  /// Load persisted baselines.
  void loadBaselines(List<BehavioralFingerprint> baselines) {
    _baselineFingerprints.clear();
    _baselineFingerprints.addAll(baselines);
  }

  void loadDriftHistory(List<double> history) {
    _driftHistory.clear();
    _driftHistory.addAll(history);
  }

  DriftResult compute({
    required List<BehavioralSnapshot> currentWeekSnapshots,
    required List<BehavioralSnapshot> historicalSnapshots,
  }) {
    if (currentWeekSnapshots.isEmpty) return DriftResult.empty();

    // ── Build current fingerprint ─────────────────────────────
    final current = _buildFingerprint(
      currentWeekSnapshots,
      DateTime.now().subtract(const Duration(days: 7)),
    );

    // ── Build or update baseline ──────────────────────────────
    final baseline = _computeBaseline(historicalSnapshots);

    if (baseline == null) {
      // Not enough history for baseline
      _baselineFingerprints.add(current);
      return DriftResult(
        currentFingerprint: current,
        cosineSimilarity: 1.0,
        driftPercentage: 0,
        isDriftAlert: false,
        driftLabel: 'Building Baseline...',
        dimensionChanges: {},
        driftHistory: List.from(_driftHistory),
      );
    }

    // ── Cosine similarity ─────────────────────────────────────
    final similarity = _cosineSimilarity(
      current.toVector(),
      baseline.toVector(),
    );

    // Drift = 1 - similarity (0 = identical, 1 = completely different)
    final driftPct = ((1 - similarity) * 100).clamp(0.0, 100.0);
    final isDrift = driftPct / 100 > DAIConstants.driftAlertThreshold;

    // Track drift history
    _driftHistory.add(driftPct);
    while (_driftHistory.length > 52) {
      _driftHistory.removeAt(0);
    }

    // ── Dimension changes ─────────────────────────────────────
    final dimChanges = _computeDimensionChanges(current, baseline);

    // ── Add to baselines ──────────────────────────────────────
    _baselineFingerprints.add(current);
    while (_baselineFingerprints.length >
        DAIConstants.baselineWeeks) {
      _baselineFingerprints.removeAt(0);
    }

    return DriftResult(
      currentFingerprint: current,
      baselineFingerprint: baseline,
      cosineSimilarity: similarity,
      driftPercentage: driftPct,
      isDriftAlert: isDrift,
      driftLabel: DriftResult.classifyDrift(driftPct),
      dimensionChanges: dimChanges,
      driftHistory: List.from(_driftHistory),
    );
  }

  /// Build a fingerprint from a set of snapshots.
  BehavioralFingerprint _buildFingerprint(
    List<BehavioralSnapshot> snapshots,
    DateTime weekStart,
  ) {
    final n = snapshots.length;

    double sumToggle = 0,
        sumMicro = 0,
        sumCircadian = 0,
        sumUnlock = 0,
        sumLoop = 0,
        sumDAI = 0;

    for (final s in snapshots) {
      sumToggle += s.toggleVelocity;
      sumMicro += s.microBurstRatio;
      sumCircadian += s.circadianRisk;
      sumUnlock += s.unlockDensity;
      sumLoop += s.compulsiveLoopScore;
      sumDAI += s.daiScore;
    }

    // Estimate average session length from toggle velocity
    // High toggle = short sessions
    final avgSessionLength =
        sumToggle > 0 ? n / (sumToggle / n + 0.1) : 0.0;

    return BehavioralFingerprint(
      weekStart: weekStart,
      avgToggleVelocity: _normalize(sumToggle / n, 10),
      avgMicroBurstRatio: sumMicro / n,
      avgCircadianRisk: sumCircadian / n,
      avgSessionLength: _normalize(avgSessionLength, 100),
      avgUnlockDensity: _normalize(sumUnlock / n, 30),
      avgLoopScore: sumLoop / n,
      avgDaiScore: sumDAI / n,
    );
  }

  /// Compute baseline fingerprint by averaging past weeks.
  BehavioralFingerprint? _computeBaseline(
      List<BehavioralSnapshot> historicalSnapshots) {
    if (historicalSnapshots.length < 10) return null; // Need at least ~2 weeks

    // Split into weekly chunks and average
    final weekAgo = DateTime.now().subtract(
        Duration(days: DAIConstants.baselineWeeks * 7));
    final baseline = historicalSnapshots
        .where((s) => s.timestamp.isAfter(weekAgo) &&
            s.timestamp.isBefore(DateTime.now().subtract(
                const Duration(days: 7))))
        .toList();

    if (baseline.isEmpty) return null;

    return _buildFingerprint(baseline, weekAgo);
  }

  /// Cosine similarity between two vectors.
  double _cosineSimilarity(List<double> a, List<double> b) {
    if (a.length != b.length || a.isEmpty) return 1.0;

    double dotProduct = 0, normA = 0, normB = 0;
    for (int i = 0; i < a.length; i++) {
      dotProduct += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }

    final denom = math.sqrt(normA) * math.sqrt(normB);
    if (denom == 0) return 1.0;

    return (dotProduct / denom).clamp(-1.0, 1.0);
  }

  /// Per-dimension change analysis.
  Map<String, double> _computeDimensionChanges(
    BehavioralFingerprint current,
    BehavioralFingerprint baseline,
  ) {
    return {
      'App Switching': _pctChange(
          current.avgToggleVelocity, baseline.avgToggleVelocity),
      'Micro Sessions': _pctChange(
          current.avgMicroBurstRatio, baseline.avgMicroBurstRatio),
      'Night Usage': _pctChange(
          current.avgCircadianRisk, baseline.avgCircadianRisk),
      'Session Length': _pctChange(
          current.avgSessionLength, baseline.avgSessionLength),
      'Phone Unlocks': _pctChange(
          current.avgUnlockDensity, baseline.avgUnlockDensity),
      'Loop Patterns': _pctChange(
          current.avgLoopScore, baseline.avgLoopScore),
      'Overall Risk': _pctChange(
          current.avgDaiScore / 100, baseline.avgDaiScore / 100),
    };
  }

  double _pctChange(double current, double baseline) {
    if (baseline == 0) return current > 0 ? 100 : 0;
    return ((current - baseline) / baseline * 100).clamp(-100.0, 100.0);
  }

  double _normalize(double value, double max) =>
      max > 0 ? (value / max).clamp(0.0, 1.0) : 0;

  /// Save state for persistence.
  Map<String, dynamic> getState() => {
        'baselines':
            _baselineFingerprints.map((f) => f.toMap()).toList(),
        'driftHistory': _driftHistory,
      };
}
