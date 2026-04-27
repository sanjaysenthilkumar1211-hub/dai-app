import '../avatar/avatar_state.dart';
import '../avatar/emotion_state.dart';

/// Maps [AvatarState] + [EmotionState] into Rive state-machine input values.
///
/// The Rive file (`brain_character.riv`) is expected to expose a single
/// state machine called **BrainStateMachine** with two numeric inputs:
///   • `daiValue`     – 0‥100  (cognitive load intensity)
///   • `emotionValue` – 0‥4    (neutral=0, happy=1, anxious=2, stressed=3, sad=4)
///
/// The state machine should define four states driven by `daiValue`:
///   Calm          0–30
///   Moderate     31–60
///   HighStrain   61–80
///   Overload     81–100
///
/// `emotionValue` is an overlay that adjusts facial expression blending.
class CharacterStateMapper {
  const CharacterStateMapper._();

  /// The name of the Rive state machine artboard.
  static const String stateMachineName = 'BrainStateMachine';

  /// Rive input key for cognitive load / DAI score.
  static const String daiInputName = 'daiValue';

  /// Rive input key for emotion overlay.
  static const String emotionInputName = 'emotionValue';

  // ── DAI Mapping ───────────────────────────────────────────────

  /// Convert a fused score (from FusionEngine) into 0‑100 Rive input.
  static double fusionToRiveDai(double fusionScore) {
    return fusionScore.clamp(0, 100);
  }

  /// Convert an [AvatarState] to a representative DAI numeric value
  /// (useful when the raw fusion score isn't available).
  static double avatarStateToDai(AvatarState state) {
    switch (state) {
      case AvatarState.calmNeutral:
        return 15;
      case AvatarState.calmHappy:
        return 10;
      case AvatarState.anxiousModerate:
        return 45;
      case AvatarState.stressedHigh:
        return 72;
      case AvatarState.overloadCritical:
        return 92;
    }
  }

  // ── Emotion Mapping ───────────────────────────────────────────

  /// Map [EmotionState] to a Rive-friendly numeric (0–4).
  static double emotionToRive(EmotionState emotion) {
    switch (emotion) {
      case EmotionState.neutral:
        return 0;
      case EmotionState.happy:
        return 1;
      case EmotionState.anxious:
        return 2;
      case EmotionState.stressed:
        return 3;
      case EmotionState.sad:
        return 4;
    }
  }

  // ── Behaviour Description (debug / accessibility) ─────────────

  /// Human description of the expected character behaviour.
  static String behaviourDescription(double daiValue) {
    if (daiValue <= 30) return 'Calm breathing, relaxed posture';
    if (daiValue <= 60) return 'Mild tension, slight brow furrow';
    if (daiValue <= 80) return 'Worried face, subtle head shake';
    return 'Strong shake, red glow, overload pulse';
  }
}
