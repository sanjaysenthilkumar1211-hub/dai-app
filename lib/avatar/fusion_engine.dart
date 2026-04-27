import 'avatar_state.dart';
import 'brain_load_state.dart';
import 'emotion_state.dart';

/// Fuses cognitive load + emotional state into a single [AvatarState].
///
/// Uses a weighted fusion score:
///   FusionScore = (DAI * 0.6) + (Strain * 0.3) + (EmotionIntensity * 0.1)
///
/// The final [AvatarState] is determined by mapping the fusion score
/// into discrete bands.
class FusionEngine {
  const FusionEngine._();

  // ── Primary API ────────────────────────────────────────────────

  /// Compute the fused [AvatarState] from behavioural + emotional inputs.
  ///
  /// [daiScore]     — raw DAI score 0–100.
  /// [strainIndex]  — cognitive strain 0–100 (from CognitiveResult).
  /// [emotion]      — current self-reported emotion.
  static AvatarState fuse({
    required double daiScore,
    required double strainIndex,
    required EmotionState emotion,
  }) {
    final score = fusionScore(
      daiScore: daiScore,
      strainIndex: strainIndex,
      emotion: emotion,
    );
    return _scoreToAvatarState(score, emotion);
  }

  /// Convenience overload using pre-classified [BrainLoadState].
  static AvatarState fuseFromStates({
    required BrainLoadState load,
    required EmotionState emotion,
  }) {
    // Use numeric weight as proxy for DAI score.
    return fuse(
      daiScore: load.numericWeight,
      strainIndex: load.numericWeight * 0.8,
      emotion: emotion,
    );
  }

  // ── Score Calculation ──────────────────────────────────────────

  /// Weighted fusion score (can exceed 100 or go below 0 by design —
  /// the mapping function clamps appropriately).
  static double fusionScore({
    required double daiScore,
    required double strainIndex,
    required EmotionState emotion,
  }) {
    return (daiScore * 0.6) +
        (strainIndex * 0.3) +
        (emotion.intensityModifier * 0.1);
  }

  // ── Brain Load Classifier ─────────────────────────────────────

  /// Derive [BrainLoadState] from raw DAI + strain.
  static BrainLoadState classifyLoad(double daiScore, double strainIndex) {
    final combined = (daiScore * 0.7) + (strainIndex * 0.3);
    if (combined >= 75) return BrainLoadState.overload;
    if (combined >= 50) return BrainLoadState.high;
    if (combined >= 28) return BrainLoadState.moderate;
    return BrainLoadState.calm;
  }

  // ── Internal Mapping ──────────────────────────────────────────

  static AvatarState _scoreToAvatarState(double score, EmotionState emotion) {
    if (score >= 70) return AvatarState.overloadCritical;
    if (score >= 50) return AvatarState.stressedHigh;
    if (score >= 30) return AvatarState.anxiousModerate;

    // Low score — differentiate by emotion.
    if (emotion == EmotionState.happy) return AvatarState.calmHappy;
    return AvatarState.calmNeutral;
  }
}
