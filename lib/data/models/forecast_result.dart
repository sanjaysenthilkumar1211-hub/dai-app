import 'prediction_result.dart';

/// Output of Engine 4 – Enhanced Forecasting Engine.
class ForecastResult {
  /// Current DAI risk score.
  final double currentRisk;

  /// Predicted risk in 2 hours.
  final double predictedRisk2Hr;

  /// Trend direction (slope).
  final double trendDirection;

  /// Rising / Stable / Declining.
  final String riskTrajectory;

  /// Recent historical DAI scores.
  final List<double> recentScores;

  /// Prediction timestamp.
  final DateTime predictedAt;

  // ── Withdrawal Tracker ────────────────────────────────────────

  /// Current time since last phone pickup (minutes).
  final double currentStreakMinutes;

  /// Longest ever streak without using phone (minutes).
  final double longestStreakMinutes;

  /// Average resistance duration (minutes).
  final double avgStreakMinutes;

  /// Whether user is currently in a streak (phone down).
  final bool isInStreak;

  /// Historical streak durations for trend display.
  final List<double> streakHistory;

  // ── Future Self Projection ────────────────────────────────────

  /// Projected annual screen time in hours.
  final double projectedAnnualHours;

  /// Projected days lost to screen time per year.
  final double projectedDaysLost;

  /// Average daily screen time in hours.
  final double avgDailyHours;

  /// Equivalent books that could be read.
  final int equivalentBooks;

  /// Equivalent walks (30 min each).
  final int equivalentWalks;

  /// Equivalent skills that could be learned (100 hr each).
  final int equivalentSkills;

  ForecastResult({
    required this.currentRisk,
    required this.predictedRisk2Hr,
    required this.trendDirection,
    required this.riskTrajectory,
    required this.recentScores,
    required this.predictedAt,
    required this.currentStreakMinutes,
    required this.longestStreakMinutes,
    required this.avgStreakMinutes,
    required this.isInStreak,
    required this.streakHistory,
    required this.projectedAnnualHours,
    required this.projectedDaysLost,
    required this.avgDailyHours,
    required this.equivalentBooks,
    required this.equivalentWalks,
    required this.equivalentSkills,
  });

  Map<String, dynamic> toMap() => {
        'currentRisk': currentRisk,
        'predictedRisk2Hr': predictedRisk2Hr,
        'trendDirection': trendDirection,
        'riskTrajectory': riskTrajectory,
        'recentScores': recentScores,
        'predictedAt': predictedAt.millisecondsSinceEpoch,
        'currentStreakMinutes': currentStreakMinutes,
        'longestStreakMinutes': longestStreakMinutes,
        'avgStreakMinutes': avgStreakMinutes,
        'isInStreak': isInStreak,
        'projectedAnnualHours': projectedAnnualHours,
        'projectedDaysLost': projectedDaysLost,
        'avgDailyHours': avgDailyHours,
      };

  /// Convert to the legacy PredictionResult for backward compatibility.
  PredictionResult toPredictionResult() {
    return PredictionResult(
      currentRisk: currentRisk,
      predictedRisk2Hr: predictedRisk2Hr,
      trendDirection: trendDirection,
      riskTrajectory: riskTrajectory,
      recentScores: recentScores,
      predictedAt: predictedAt,
    );
  }

  static ForecastResult empty() => ForecastResult(
        currentRisk: 0,
        predictedRisk2Hr: 0,
        trendDirection: 0,
        riskTrajectory: 'Insufficient Data',
        recentScores: [],
        predictedAt: DateTime.now(),
        currentStreakMinutes: 0,
        longestStreakMinutes: 0,
        avgStreakMinutes: 0,
        isInStreak: false,
        streakHistory: [],
        projectedAnnualHours: 0,
        projectedDaysLost: 0,
        avgDailyHours: 0,
        equivalentBooks: 0,
        equivalentWalks: 0,
        equivalentSkills: 0,
      );
}
