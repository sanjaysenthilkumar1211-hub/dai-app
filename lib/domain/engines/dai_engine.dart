import '../../core/constants.dart';
import '../../core/utils/math_utils.dart';
import '../../data/models/dai_result.dart';
import 'feature_engine.dart';

/// Computes the Digital Addiction Index (0–100) from a [FeatureVector].
class DAIEngine {
  DAIResult compute(FeatureVector features, Map<String, String> appNames) {
    // ── Normalise each feature to [0, 1] ──────────────────────
    final normToggle = MathUtils.normalize(
        features.toggleVelocity, DAIConstants.maxTogglesPerMinute);
    final normMicro = features.microBurstRatio;
    final normCircadian = features.circadianRisk;
    final normLoop = features.repetitionLoopScore;
    final normTrend = (features.trendSlope + 1) / 2; // [-1,1] → [0,1]
    final normUnlock = MathUtils.normalize(
        features.unlockDensity, DAIConstants.maxUnlocksPerHour);

    // ── Weighted sum ──────────────────────────────────────────
    final score = (DAIConstants.wToggleVelocity * normToggle +
            DAIConstants.wMicroBurst * normMicro +
            DAIConstants.wCircadian * normCircadian +
            DAIConstants.wRepetitionLoop * normLoop +
            DAIConstants.wTrendSlope * normTrend +
            DAIConstants.wUnlockDensity * normUnlock) *
        100;

    final clamped = score.clamp(0.0, 100.0);

    // ── Feature breakdown (display %) ─────────────────────────
    final breakdown = {
      'App Switching Speed': (normToggle * 100).clamp(0.0, 100.0),
      'Quick App Opens': (normMicro * 100).clamp(0.0, 100.0),
      'Late Night Usage': (normCircadian * 100).clamp(0.0, 100.0),
      'Repetitive Patterns': (normLoop * 100).clamp(0.0, 100.0),
      'Usage Trend': (normTrend * 100).clamp(0.0, 100.0),
    };

    // Raw unlock count for display
    final unlockCount = features.unlockCount;

    // ── Top apps ──────────────────────────────────────────────
    final sorted = features.appOpenCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final topApps = sorted
        .take(5)
        .map((e) => AppRanking(
              packageName: e.key,
              appName: appNames[e.key] ?? _fallbackName(e.key),
              openCount: e.value,
              totalForeground: Duration.zero,
            ))
        .toList();

    return DAIResult(
      score: clamped,
      riskLevel: DAIResult.classifyRisk(clamped),
      featureBreakdown: breakdown,
      unlockCount: unlockCount,
      topApps: topApps,
      computedAt: DateTime.now(),
    );
  }

  static String _fallbackName(String pkg) {
    if (pkg.isEmpty) return 'Unknown';
    final last = pkg.split('.').last;
    return last[0].toUpperCase() + last.substring(1);
  }
}
