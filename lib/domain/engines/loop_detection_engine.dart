import '../../data/models/usage_event.dart';

/// A detected compulsive switching pattern.
class LoopPattern {
  final List<String> sequence;
  final int repetitions;
  final Duration span;

  LoopPattern({
    required this.sequence,
    required this.repetitions,
    required this.span,
  });

  String get description {
    final apps =
        sequence.map((p) => p.split('.').last).join(' ↔ ');
    return '$apps (${repetitions}x in ${span.inMinutes} min)';
  }
}

/// Detects dopamine‑loop switching patterns (A↔B, A→B→C cycles).
class LoopDetectionEngine {
  /// Find all compulsive loop patterns.
  List<LoopPattern> detectLoops(List<UsageEvent> events) {
    if (events.length < 6) return [];

    final sorted = List<UsageEvent>.from(events)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    final patterns = <LoopPattern>[
      ..._detect2AppLoops(sorted),
      ..._detect3AppLoops(sorted),
    ];

    patterns.sort((a, b) => b.repetitions.compareTo(a.repetitions));
    return patterns.take(5).toList();
  }

  /// Overall compulsive loop score (0‑1).
  double computeLoopScore(List<UsageEvent> events) {
    final loops = detectLoops(events);
    if (loops.isEmpty) return 0;
    final maxReps = loops.first.repetitions;
    final maxSpanMin = loops.first.span.inMinutes;
    if (maxSpanMin <= 0) return 0;
    final intensity = maxReps / maxSpanMin;
    return (intensity / 2.0).clamp(0.0, 1.0);
  }

  // ── Private detectors ─────────────────────────────────────

  List<LoopPattern> _detect2AppLoops(List<UsageEvent> sorted) {
    final patterns = <LoopPattern>[];
    final pkgs = sorted.map((e) => e.packageName).toList();

    int i = 0;
    while (i < pkgs.length - 3) {
      final a = pkgs[i], b = pkgs[i + 1];
      if (a == b) {
        i++;
        continue;
      }
      int reps = 0, j = i;
      while (
          j + 1 < pkgs.length && pkgs[j] == a && pkgs[j + 1] == b) {
        reps++;
        j += 2;
      }
      if (reps >= 3) {
        patterns.add(LoopPattern(
          sequence: [a, b],
          repetitions: reps,
          span: Duration(
              milliseconds: sorted[j - 1].timestamp - sorted[i].timestamp),
        ));
      }
      i = reps > 1 ? j : i + 1;
    }
    return patterns;
  }

  List<LoopPattern> _detect3AppLoops(List<UsageEvent> sorted) {
    final patterns = <LoopPattern>[];
    final pkgs = sorted.map((e) => e.packageName).toList();

    int i = 0;
    while (i < pkgs.length - 5) {
      final a = pkgs[i], b = pkgs[i + 1], c = pkgs[i + 2];
      if (a == b || b == c || a == c) {
        i++;
        continue;
      }
      int reps = 0, j = i;
      while (j + 2 < pkgs.length &&
          pkgs[j] == a &&
          pkgs[j + 1] == b &&
          pkgs[j + 2] == c) {
        reps++;
        j += 3;
      }
      if (reps >= 2) {
        patterns.add(LoopPattern(
          sequence: [a, b, c],
          repetitions: reps,
          span: Duration(
              milliseconds: sorted[j - 1].timestamp - sorted[i].timestamp),
        ));
      }
      i = reps > 1 ? j : i + 1;
    }
    return patterns;
  }
}
