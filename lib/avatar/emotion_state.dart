/// User's self-reported emotional state.
enum EmotionState {
  neutral,
  happy,
  anxious,
  stressed,
  sad;

  /// Display emoji for the mood selector.
  String get emoji {
    switch (this) {
      case EmotionState.neutral:
        return '😐';
      case EmotionState.happy:
        return '🙂';
      case EmotionState.anxious:
        return '😟';
      case EmotionState.stressed:
        return '😫';
      case EmotionState.sad:
        return '😢';
    }
  }

  /// Human-readable label.
  String get label {
    switch (this) {
      case EmotionState.neutral:
        return 'Neutral';
      case EmotionState.happy:
        return 'Happy';
      case EmotionState.anxious:
        return 'Anxious';
      case EmotionState.stressed:
        return 'Stressed';
      case EmotionState.sad:
        return 'Sad';
    }
  }

  /// Intensity modifier for the fusion score.
  /// Positive = worsens avatar state, negative = improves it.
  double get intensityModifier {
    switch (this) {
      case EmotionState.happy:
        return -10;
      case EmotionState.neutral:
        return 0;
      case EmotionState.sad:
        return 5;
      case EmotionState.anxious:
        return 10;
      case EmotionState.stressed:
        return 20;
    }
  }

  /// Parse from a stored string. Defaults to [neutral].
  static EmotionState fromString(String? value) {
    if (value == null) return EmotionState.neutral;
    return EmotionState.values.firstWhere(
      (e) => e.name == value,
      orElse: () => EmotionState.neutral,
    );
  }
}
