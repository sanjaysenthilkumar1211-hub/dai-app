import '../../core/constants.dart';
import '../../data/models/cognitive_result.dart';
import '../../data/models/dai_result.dart';
import '../../data/models/prediction_result.dart';
import 'loop_detection_engine.dart';

/// Severity of a triggered intervention.
enum InterventionLevel { none, gentle, moderate, urgent }

/// A single intervention recommendation.
class Intervention {
  final InterventionLevel level;
  final String title;
  final String message;
  final String? suggestion;
  final DateTime triggeredAt;

  Intervention({
    required this.level,
    required this.title,
    required this.message,
    this.suggestion,
    required this.triggeredAt,
  });
}

/// Decides *when* and *how* to intervene based on all scores.
class InterventionEngine {
  Intervention? _last;
  DateTime? _lastTime;

  static const _cooldown = Duration(minutes: 15);

  Intervention? evaluate({
    required DAIResult dai,
    required CognitiveResult cognitive,
    required PredictionResult prediction,
    required List<LoopPattern> loops,
  }) {
    if (_lastTime != null &&
        DateTime.now().difference(_lastTime!) < _cooldown) {
      return _last;
    }

    final candidates = <Intervention>[];

    // DAI threshold
    if (dai.score >= DAIConstants.interventionThreshold) {
      candidates.add(Intervention(
        level: InterventionLevel.urgent,
        title: '⚠️ You\'re Using Your Phone Too Much',
        message:
            'Your addiction score is ${dai.score.toStringAsFixed(0)} out of 100. '
            'This means you\'re spending way too much time on your phone right now.',
        suggestion:
            'Put your phone down for 20 minutes. Try taking a walk or some deep breaths.',
        triggeredAt: DateTime.now(),
      ));
    }

    // Cognitive overload
    if (cognitive.strainIndex >= 75) {
      candidates.add(Intervention(
        level: InterventionLevel.urgent,
        title: '🧠 Your Brain Needs a Break',
        message: 'Your mind is tired from too much screen time. Time to rest your eyes and brain.',
        suggestion: 'Close all apps and look away from screens for at least 10 minutes.',
        triggeredAt: DateTime.now(),
      ));
    }

    // Compulsive loops
    if (loops.isNotEmpty && loops.first.repetitions >= 4) {
      final loop = loops.first;
      candidates.add(Intervention(
        level: InterventionLevel.moderate,
        title: '🔄 You\'re Switching Apps Repeatedly',
        message:
            'You opened the same apps ${loop.repetitions} times '
            'in just ${loop.span.inMinutes} minutes — that\'s a sign of restless scrolling.',
        suggestion:
            'Your brain is looking for quick entertainment. '
            'Try putting your phone away for 15 minutes instead.',
        triggeredAt: DateTime.now(),
      ));
    }

    // Rising prediction
    if (prediction.predictedRisk2Hr > DAIConstants.interventionThreshold &&
        prediction.riskTrajectory == 'Rising') {
      candidates.add(Intervention(
        level: InterventionLevel.gentle,
        title: '📈 Your Usage Is Going Up',
        message:
            'At this rate, your addiction score could reach '
            '${prediction.predictedRisk2Hr.toStringAsFixed(0)} in 2 hours. '
            'Your phone usage is increasing.',
        suggestion: 'Now is a good time to switch to something productive or take a break.',
        triggeredAt: DateTime.now(),
      ));
    }

    // Moderate zone nudge
    if (dai.score >= DAIConstants.moderateRiskThreshold &&
        dai.score < DAIConstants.interventionThreshold) {
      candidates.add(Intervention(
        level: InterventionLevel.gentle,
        title: '💡 Heads Up — Watch Your Screen Time',
        message: 'Your phone usage is getting higher than normal. Stay aware.',
        suggestion: 'Think about how you want to spend the next 30 minutes.',
        triggeredAt: DateTime.now(),
      ));
    }

    if (candidates.isEmpty) {
      _last = null;
      return null;
    }

    candidates.sort((a, b) => b.level.index.compareTo(a.level.index));
    _last = candidates.first;
    _lastTime = DateTime.now();
    return _last;
  }

  Intervention? get lastIntervention => _last;
}
