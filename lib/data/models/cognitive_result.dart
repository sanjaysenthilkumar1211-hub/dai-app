/// Output of the Cognitive Strain Index engine.
class CognitiveResult {
  final double strainIndex; // 0‑100
  final double mentalFatigue; // 0‑1
  final double attentionFragmentation; // 0‑1
  final double nightDrift; // 0‑1
  final String stateLabel;

  CognitiveResult({
    required this.strainIndex,
    required this.mentalFatigue,
    required this.attentionFragmentation,
    required this.nightDrift,
    required this.stateLabel,
  });

  static String classifyState(double csi) {
    if (csi >= 75) return 'Mind Overloaded';
    if (csi >= 50) return 'Getting Tired';
    if (csi >= 25) return 'Slightly Busy';
    return 'Fresh & Focused';
  }
}
