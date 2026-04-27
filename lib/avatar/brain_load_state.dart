/// Cognitive load classification derived from DAI score + strain index.
enum BrainLoadState {
  calm,
  moderate,
  high,
  overload;

  /// Map a raw DAI score (0–100) to a [BrainLoadState].
  static BrainLoadState fromDaiScore(double score) {
    if (score >= 80) return BrainLoadState.overload;
    if (score >= 55) return BrainLoadState.high;
    if (score >= 30) return BrainLoadState.moderate;
    return BrainLoadState.calm;
  }

  /// Numeric weight used by the fusion engine (0–100 scale).
  double get numericWeight {
    switch (this) {
      case BrainLoadState.calm:
        return 10;
      case BrainLoadState.moderate:
        return 40;
      case BrainLoadState.high:
        return 70;
      case BrainLoadState.overload:
        return 95;
    }
  }
}
