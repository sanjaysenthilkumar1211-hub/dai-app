import '../../data/models/cognitive_result.dart';
import 'feature_engine.dart';

/// Computes the Cognitive Strain Index (CSI) from a [FeatureVector].
class CognitiveEngine {
  CognitiveResult compute(FeatureVector features) {
    // Mental fatigue
    final mentalFatigue = (0.4 * _sigmoid(features.toggleVelocity, 5.0) +
            0.3 * features.microBurstRatio +
            0.3 * _sigmoid(features.unlockDensity, 15.0))
        .clamp(0.0, 1.0);

    // Attention fragmentation
    final attentionFrag = (0.5 * features.microBurstRatio +
            0.3 * features.repetitionLoopScore +
            0.2 * _sigmoid(features.toggleVelocity, 8.0))
        .clamp(0.0, 1.0);

    // Night drift
    final nightDrift = features.circadianRisk;

    // Weighted CSI
    final csi =
        (0.40 * mentalFatigue + 0.35 * attentionFrag + 0.25 * nightDrift) *
            100;
    final clamped = csi.clamp(0.0, 100.0);

    return CognitiveResult(
      strainIndex: clamped,
      mentalFatigue: mentalFatigue,
      attentionFragmentation: attentionFrag,
      nightDrift: nightDrift,
      stateLabel: CognitiveResult.classifyState(clamped),
    );
  }

  /// Sigmoid‑style normalisation: maps `[0, ∞)` to `[0, 1)`.
  double _sigmoid(double value, double mid) => value / (value + mid);
}
