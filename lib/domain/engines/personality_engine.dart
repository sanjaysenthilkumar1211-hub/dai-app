import '../../data/models/behavioral_snapshot.dart';
import '../../data/models/digital_personality.dart';

/// Classifies the user's digital personality from historical snapshots.
class PersonalityEngine {
  DigitalPersonality classify(List<BehavioralSnapshot> snapshots) {
    if (snapshots.isEmpty) {
      return DigitalPersonality(
        type: PersonalityType.balanced,
        label: 'Balanced',
        description: 'Not enough data to classify',
        emoji: '⚖️',
        traits: {},
      );
    }

    final n = snapshots.length;
    double avgToggle = 0,
        avgMicro = 0,
        avgCircadian = 0,
        avgLoop = 0,
        avgUnlock = 0;

    for (final s in snapshots) {
      avgToggle += s.toggleVelocity;
      avgMicro += s.microBurstRatio;
      avgCircadian += s.circadianRisk;
      avgLoop += s.repetitionLoopScore;
      avgUnlock += s.unlockDensity;
    }

    avgToggle /= n;
    avgMicro /= n;
    avgCircadian /= n;
    avgLoop /= n;
    avgUnlock /= n;

    // Normalise raw averages to [0, 1] for display
    final traits = <String, double>{
      'App Switching': (avgToggle / 10).clamp(0.0, 1.0),
      'Quick Opens': avgMicro.clamp(0.0, 1.0),
      'Late Night Use': avgCircadian.clamp(0.0, 1.0),
      'Repetitive Use': avgLoop.clamp(0.0, 1.0),
      'Phone Unlocks': (avgUnlock / 30).clamp(0.0, 1.0),
    };

    // Score each archetype
    final scores = <PersonalityType, double>{
      PersonalityType.explorer:
          (avgToggle / 10) * 0.6 + (1 - avgLoop) * 0.4,
      PersonalityType.binger:
          (1 - avgToggle / 10) * 0.5 + (1 - avgMicro) * 0.5,
      PersonalityType.nightOwl: avgCircadian * 0.8 + (avgUnlock / 30) * 0.2,
      PersonalityType.stressScroller:
          avgMicro * 0.4 + (avgToggle / 10) * 0.3 + (avgUnlock / 30) * 0.3,
    };

    final avgRisk =
        snapshots.map((s) => s.daiScore).reduce((a, b) => a + b) / n;
    scores[PersonalityType.balanced] = (1 - avgRisk / 100) * 0.8;

    final sorted = scores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final winner = sorted.first.key;
    final meta = DigitalPersonality.metadata[winner]!;

    return DigitalPersonality(
      type: winner,
      label: meta['label']!,
      description: meta['description']!,
      emoji: meta['emoji']!,
      traits: traits,
    );
  }
}
