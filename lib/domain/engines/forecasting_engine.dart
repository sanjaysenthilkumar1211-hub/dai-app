import 'dart:math' as math;

import '../../core/utils/math_utils.dart';
import '../../data/models/behavioral_snapshot.dart';
import '../../data/models/forecast_result.dart';
import '../../data/models/usage_event.dart';

/// Engine 4 – Enhanced Forecasting Engine.
///
/// Includes:
/// - 2-hour risk prediction via rolling regression
/// - Withdrawal Tracker (longest phone-free streak)
/// - Future Self Projection (annual usage projection)
class ForecastingEngine {
  double _longestStreakMinutes = 0;
  final List<double> _streakHistory = [];
  DateTime? _lastPickupTime;

  /// Load persisted state.
  void loadState({
    double longestStreak = 0,
    List<double>? streakHistory,
    DateTime? lastPickup,
  }) {
    _longestStreakMinutes = longestStreak;
    if (streakHistory != null) _streakHistory.addAll(streakHistory);
    _lastPickupTime = lastPickup;
  }

  ForecastResult compute({
    required List<BehavioralSnapshot> snapshots,
    required List<UsageEvent> events,
    required double avgDailyScreenMinutes,
  }) {
    // ── 2-Hour Risk Prediction ────────────────────────────────
    final predResult = _predict2HourRisk(snapshots);

    // ── Withdrawal Tracker ────────────────────────────────────
    final withdrawal = _computeWithdrawal(events);

    // ── Future Self Projection ────────────────────────────────
    final projection = _computeProjection(avgDailyScreenMinutes);

    return ForecastResult(
      currentRisk: predResult.$1,
      predictedRisk2Hr: predResult.$2,
      trendDirection: predResult.$3,
      riskTrajectory: predResult.$4,
      recentScores: predResult.$5,
      predictedAt: DateTime.now(),
      currentStreakMinutes: withdrawal.$1,
      longestStreakMinutes: _longestStreakMinutes,
      avgStreakMinutes: withdrawal.$2,
      isInStreak: withdrawal.$3,
      streakHistory: List.from(_streakHistory),
      projectedAnnualHours: projection.$1,
      projectedDaysLost: projection.$2,
      avgDailyHours: projection.$3,
      equivalentBooks: projection.$4,
      equivalentWalks: projection.$5,
      equivalentSkills: projection.$6,
    );
  }

  /// 2-hour risk predictor using linear regression.
  (double, double, double, String, List<double>) _predict2HourRisk(
      List<BehavioralSnapshot> snapshots) {
    if (snapshots.isEmpty) {
      return (0.0, 0.0, 0.0, 'Insufficient Data', <double>[]);
    }

    final scores = snapshots.map((s) => s.daiScore).toList();
    final currentRisk = scores.last;

    if (scores.length < 3) {
      return (
        currentRisk,
        currentRisk,
        0.0,
        'Insufficient Data',
        scores,
      );
    }

    final x = List.generate(scores.length, (i) => i.toDouble());
    final (slope, intercept) = MathUtils.linearRegression(x, scores);

    const stepsAhead = 24; // 2hr at 5-min intervals
    final predicted =
        (slope * (scores.length + stepsAhead) + intercept).clamp(0.0, 100.0);

    final String trajectory;
    if (slope > 0.5) {
      trajectory = 'Rising';
    } else if (slope < -0.5) {
      trajectory = 'Declining';
    } else {
      trajectory = 'Stable';
    }

    final recent =
        scores.length > 12 ? scores.sublist(scores.length - 12) : scores;

    return (currentRisk, predicted, slope, trajectory, recent);
  }

  /// Withdrawal tracker: compute current streak and update records.
  (double, double, bool) _computeWithdrawal(List<UsageEvent> events) {
    if (events.isEmpty) {
      final now = DateTime.now();
      if (_lastPickupTime != null) {
        final currentStreak =
            now.difference(_lastPickupTime!).inMinutes.toDouble();
        if (currentStreak > _longestStreakMinutes) {
          _longestStreakMinutes = currentStreak;
        }
        return (currentStreak, _avgStreak(), true);
      }
      return (0, _avgStreak(), false);
    }

    final sorted = List<UsageEvent>.from(events)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    // Find gaps between events (phone-down periods)
    for (int i = 1; i < sorted.length; i++) {
      final gap =
          (sorted[i].timestamp - sorted[i - 1].timestamp) / 60000.0;
      if (gap > 5) {
        // At least 5 minutes gap = a streak
        _streakHistory.add(gap);
        if (gap > _longestStreakMinutes) {
          _longestStreakMinutes = gap;
        }
      }
    }

    // Current streak = time since last event
    _lastPickupTime = DateTime.fromMillisecondsSinceEpoch(
        sorted.last.timestamp);
    final currentStreak =
        DateTime.now().difference(_lastPickupTime!).inMinutes.toDouble();
    final isInStreak = currentStreak > 5;

    // Keep only last 100 streaks
    while (_streakHistory.length > 100) {
      _streakHistory.removeAt(0);
    }

    return (math.max(0, currentStreak), _avgStreak(), isInStreak);
  }

  double _avgStreak() {
    if (_streakHistory.isEmpty) return 0;
    return _streakHistory.reduce((a, b) => a + b) / _streakHistory.length;
  }

  /// Future Self Projection.
  (double, double, double, int, int, int) _computeProjection(
      double avgDailyScreenMinutes) {
    final avgDailyHours = avgDailyScreenMinutes / 60.0;
    final annualHours = avgDailyHours * 365;
    final daysLost = annualHours / 24;

    // Equivalents:
    // Average book = ~6 hours to read
    final books = (annualHours / 6).floor();
    // 30-min walk
    final walks = (annualHours * 2).floor();
    // Skill = ~100 hours to learn basics
    final skills = (annualHours / 100).floor();

    return (annualHours, daysLost, avgDailyHours, books, walks, skills);
  }

  /// Save state for persistence.
  Map<String, dynamic> getState() => {
        'longestStreakMinutes': _longestStreakMinutes,
        'streakHistory': _streakHistory,
        'lastPickupTime': _lastPickupTime?.millisecondsSinceEpoch,
      };
}
