/// Output of the 2‑hour behavioural risk forecaster.
class PredictionResult {
  final double currentRisk;
  final double predictedRisk2Hr;
  final double trendDirection; // positive → rising
  final String riskTrajectory; // Rising / Stable / Declining
  final List<double> recentScores;
  final DateTime predictedAt;

  PredictionResult({
    required this.currentRisk,
    required this.predictedRisk2Hr,
    required this.trendDirection,
    required this.riskTrajectory,
    required this.recentScores,
    required this.predictedAt,
  });
}
