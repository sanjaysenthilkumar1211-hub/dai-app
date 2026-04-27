import 'dart:math' as math;

/// Pure‑math helpers used across DAI engines.
class MathUtils {
  MathUtils._();

  /// Simple OLS linear regression.
  /// Returns `(slope, intercept)`.
  static (double, double) linearRegression(
      List<double> x, List<double> y) {
    if (x.length != y.length || x.length < 2) return (0.0, 0.0);

    final n = x.length;
    double sumX = 0, sumY = 0, sumXY = 0, sumX2 = 0;

    for (int i = 0; i < n; i++) {
      sumX += x[i];
      sumY += y[i];
      sumXY += x[i] * y[i];
      sumX2 += x[i] * x[i];
    }

    final denom = n * sumX2 - sumX * sumX;
    if (denom == 0) return (0.0, sumY / n);

    final slope = (n * sumXY - sumX * sumY) / denom;
    final intercept = (sumY - slope * sumX) / n;

    return (slope, intercept);
  }

  /// Normalize [value] into `[0, 1]` given a [max] cap.
  static double normalize(double value, double max) {
    if (max <= 0) return 0;
    return (value / max).clamp(0.0, 1.0);
  }

  /// Exponential moving average with smoothing factor [alpha].
  static double ema(List<double> values, double alpha) {
    if (values.isEmpty) return 0;
    double result = values.first;
    for (int i = 1; i < values.length; i++) {
      result = alpha * values[i] + (1 - alpha) * result;
    }
    return result;
  }

  /// Population standard deviation.
  static double stdDev(List<double> values) {
    if (values.length < 2) return 0;
    final mean = values.reduce((a, b) => a + b) / values.length;
    final variance = values
            .map((v) => (v - mean) * (v - mean))
            .reduce((a, b) => a + b) /
        values.length;
    return math.sqrt(variance);
  }

  /// Cosine similarity between two vectors (returns -1 to 1).
  static double cosineSimilarity(List<double> a, List<double> b) {
    if (a.length != b.length || a.isEmpty) return 1.0;
    double dot = 0, normA = 0, normB = 0;
    for (int i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }
    final denom = math.sqrt(normA) * math.sqrt(normB);
    if (denom == 0) return 1.0;
    return (dot / denom).clamp(-1.0, 1.0);
  }
}
