import '../../core/utils/math_utils.dart';
import '../../data/models/behavioral_snapshot.dart';
import '../../data/models/prediction_result.dart';

/// 2‑hour risk predictor using rolling linear regression.
class PredictionEngine {
  PredictionResult predict(List<BehavioralSnapshot> snapshots) {
    if (snapshots.isEmpty) {
      return PredictionResult(
        currentRisk: 0,
        predictedRisk2Hr: 0,
        trendDirection: 0,
        riskTrajectory: 'Stable',
        recentScores: [],
        predictedAt: DateTime.now(),
      );
    }

    final scores = snapshots.map((s) => s.daiScore).toList();
    final currentRisk = scores.last;

    if (scores.length < 3) {
      return PredictionResult(
        currentRisk: currentRisk,
        predictedRisk2Hr: currentRisk,
        trendDirection: 0,
        riskTrajectory: 'Insufficient Data',
        recentScores: scores,
        predictedAt: DateTime.now(),
      );
    }

    // Time‑indexed regression
    final x = List.generate(scores.length, (i) => i.toDouble());
    final (slope, intercept) = MathUtils.linearRegression(x, scores);

    // 2 hr ≈ 24 steps at 5‑min intervals
    const stepsAhead = 24;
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

    return PredictionResult(
      currentRisk: currentRisk,
      predictedRisk2Hr: predicted,
      trendDirection: slope,
      riskTrajectory: trajectory,
      recentScores:
          scores.length > 12 ? scores.sublist(scores.length - 12) : scores,
      predictedAt: DateTime.now(),
    );
  }
}
