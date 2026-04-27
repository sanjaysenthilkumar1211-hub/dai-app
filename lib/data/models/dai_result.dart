/// Risk classification bands.
enum RiskLevel { healthy, moderate, high }

/// Immutable result of the DAI scoring pipeline.
class DAIResult {
  final double score;
  final RiskLevel riskLevel;
  final Map<String, double> featureBreakdown;
  final int unlockCount;
  final List<AppRanking> topApps;
  final DateTime computedAt;

  DAIResult({
    required this.score,
    required this.riskLevel,
    required this.featureBreakdown,
    required this.unlockCount,
    required this.topApps,
    required this.computedAt,
  });

  static RiskLevel classifyRisk(double score) {
    if (score >= 65) return RiskLevel.high;
    if (score >= 35) return RiskLevel.moderate;
    return RiskLevel.healthy;
  }
}

/// Per‑app ranking entry.
class AppRanking {
  final String packageName;
  final String appName;
  final int openCount;
  final Duration totalForeground;

  AppRanking({
    required this.packageName,
    required this.appName,
    required this.openCount,
    required this.totalForeground,
  });
}
