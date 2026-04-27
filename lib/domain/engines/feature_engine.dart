import 'dart:math';

import '../../core/constants.dart';
import '../../core/utils/math_utils.dart';
import '../../data/models/usage_event.dart';

/// Computed behavioural feature vector – input to all scoring engines.
class FeatureVector {
  final double toggleVelocity;
  final double microBurstRatio;
  final double circadianRisk;
  final double repetitionLoopScore;
  final double trendSlope;
  final double unlockDensity;
  final int unlockCount;
  final int totalEvents;
  final int uniqueApps;
  final Map<String, int> appOpenCounts;

  FeatureVector({
    required this.toggleVelocity,
    required this.microBurstRatio,
    required this.circadianRisk,
    required this.repetitionLoopScore,
    required this.trendSlope,
    required this.unlockDensity,
    required this.unlockCount,
    required this.totalEvents,
    required this.uniqueApps,
    required this.appOpenCounts,
  });
}

/// Extracts a [FeatureVector] from raw [UsageEvent] data.
class FeatureEngine {
  FeatureVector compute(
    List<UsageEvent> events, {
    int unlockCount = 0,
    List<double>? historicalScores,
  }) {
    if (events.isEmpty) {
      return FeatureVector(
        toggleVelocity: 0,
        microBurstRatio: 0,
        circadianRisk: 0,
        repetitionLoopScore: 0,
        trendSlope: 0,
        unlockDensity: 0,
        unlockCount: unlockCount,
        totalEvents: 0,
        uniqueApps: 0,
        appOpenCounts: {},
      );
    }

    final sorted = List<UsageEvent>.from(events)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    return FeatureVector(
      toggleVelocity: _toggleVelocity(sorted),
      microBurstRatio: _microBurstRatio(sorted),
      circadianRisk: _circadianRisk(sorted),
      repetitionLoopScore: _repetitionLoop(sorted),
      trendSlope: _trendSlope(historicalScores ?? []),
      unlockDensity: _unlockDensity(unlockCount, sorted),
      unlockCount: unlockCount,
      totalEvents: sorted.length,
      uniqueApps: sorted.map((e) => e.packageName).toSet().length,
      appOpenCounts: _appCounts(sorted),
    );
  }

  // ── Individual feature extractors ────────────────────────────

  /// App switches per minute.
  double _toggleVelocity(List<UsageEvent> events) {
    if (events.length < 2) return 0;
    int switches = 0;
    for (int i = 1; i < events.length; i++) {
      if (events[i].packageName != events[i - 1].packageName) switches++;
    }
    final spanMin =
        (events.last.timestamp - events.first.timestamp) / 60000.0;
    return spanMin > 0 ? switches / spanMin : 0;
  }

  /// Fraction of inter‑event gaps shorter than [microBurstSeconds].
  double _microBurstRatio(List<UsageEvent> events) {
    if (events.length < 2) return 0;
    int total = 0, micro = 0;
    for (int i = 0; i < events.length - 1; i++) {
      final gap = (events[i + 1].timestamp - events[i].timestamp) / 1000.0;
      if (gap > 0 && gap < 300) {
        total++;
        if (gap < DAIConstants.microBurstSeconds) micro++;
      }
    }
    return total > 0 ? micro / total : 0;
  }

  /// Proportion of events during the high‑risk circadian band.
  double _circadianRisk(List<UsageEvent> events) {
    if (events.isEmpty) return 0;
    int night = 0;
    for (final e in events) {
      final h = e.dateTime.hour;
      if (h >= DAIConstants.circadianStartHour ||
          h < DAIConstants.circadianEndHour) {
        night++;
      }
    }
    return night / events.length;
  }

  /// Detects A→B→A→B patterns.
  double _repetitionLoop(List<UsageEvent> events) {
    if (events.length < 4) return 0;
    final pkgs = events.map((e) => e.packageName).toList();
    int loops = 0, checks = 0;
    for (int i = 0; i < pkgs.length - 3; i++) {
      checks++;
      if (pkgs[i] == pkgs[i + 2] &&
          pkgs[i + 1] == pkgs[i + 3] &&
          pkgs[i] != pkgs[i + 1]) {
        loops++;
      }
    }
    return checks > 0 ? (loops / checks).clamp(0.0, 1.0) : 0;
  }

  /// Growth rate derived from historical DAI scores.
  double _trendSlope(List<double> scores) {
    if (scores.length < 3) return 0;
    final x = List.generate(scores.length, (i) => i.toDouble());
    final (slope, _) = MathUtils.linearRegression(x, scores);
    return (slope / 10.0).clamp(-1.0, 1.0);
  }

  /// Unlocks per hour.
  double _unlockDensity(int unlocks, List<UsageEvent> events) {
    if (events.length < 2) return unlocks.toDouble();
    final spanHr =
        (events.last.timestamp - events.first.timestamp) / 3600000.0;
    return spanHr > 0 ? unlocks / max(spanHr, 1.0) : unlocks.toDouble();
  }

  Map<String, int> _appCounts(List<UsageEvent> events) {
    final counts = <String, int>{};
    for (final e in events) {
      counts[e.packageName] = (counts[e.packageName] ?? 0) + 1;
    }
    return counts;
  }
}
