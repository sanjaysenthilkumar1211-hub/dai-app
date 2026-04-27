import 'dart:ui';

/// Final fused avatar state that drives visual behavior.
enum AvatarState {
  calmNeutral,
  calmHappy,
  anxiousModerate,
  stressedHigh,
  overloadCritical;

  // ── Visual Parameters ─────────────────────────────────────────

  /// Primary glow colour for this state.
  Color get glowColor {
    switch (this) {
      case AvatarState.calmNeutral:
        return const Color(0xFF00F5FF); // soft cyan
      case AvatarState.calmHappy:
        return const Color(0xFF00FFAE); // bright green
      case AvatarState.anxiousModerate:
        return const Color(0xFFFFD93D); // yellow
      case AvatarState.stressedHigh:
        return const Color(0xFFFF6B35); // orange-red
      case AvatarState.overloadCritical:
        return const Color(0xFFFF3D71); // red
    }
  }

  /// Secondary accent colour for aura layering.
  Color get auraColor {
    switch (this) {
      case AvatarState.calmNeutral:
        return const Color(0xFF6C5CE7); // purple tint
      case AvatarState.calmHappy:
        return const Color(0xFF00F5FF); // cyan
      case AvatarState.anxiousModerate:
        return const Color(0xFFFF6B35); // orange
      case AvatarState.stressedHigh:
        return const Color(0xFFFF3D71); // red
      case AvatarState.overloadCritical:
        return const Color(0xFFFF0050); // deep red
    }
  }

  /// Breathing animation duration in milliseconds.
  int get breathingDurationMs {
    switch (this) {
      case AvatarState.calmNeutral:
        return 4000;
      case AvatarState.calmHappy:
        return 3500;
      case AvatarState.anxiousModerate:
        return 2500;
      case AvatarState.stressedHigh:
        return 1800;
      case AvatarState.overloadCritical:
        return 1200;
    }
  }

  /// Glow radius spread factor.
  double get glowSpread {
    switch (this) {
      case AvatarState.calmNeutral:
        return 20;
      case AvatarState.calmHappy:
        return 25;
      case AvatarState.anxiousModerate:
        return 30;
      case AvatarState.stressedHigh:
        return 38;
      case AvatarState.overloadCritical:
        return 45;
    }
  }

  /// Whether the shake effect should be active.
  bool get shouldShake {
    return this == AvatarState.stressedHigh ||
        this == AvatarState.overloadCritical;
  }

  /// Whether the flicker effect should be active.
  bool get shouldFlicker {
    return this == AvatarState.overloadCritical;
  }

  /// Whether a stress overlay should be shown.
  bool get showStressOverlay {
    return this == AvatarState.stressedHigh ||
        this == AvatarState.overloadCritical;
  }

  /// Human-readable label.
  String get label {
    switch (this) {
      case AvatarState.calmNeutral:
        return 'Calm';
      case AvatarState.calmHappy:
        return 'Positive';
      case AvatarState.anxiousModerate:
        return 'Elevated';
      case AvatarState.stressedHigh:
        return 'Stressed';
      case AvatarState.overloadCritical:
        return 'Overload';
    }
  }
}
