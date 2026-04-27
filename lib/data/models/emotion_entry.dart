/// A single emotion check-in entry for the Emotion Mapping module.
class EmotionEntry {
  final DateTime timestamp;
  final String packageName;
  final String appName;

  /// Mood before using the app (1-5, 1=terrible, 5=great).
  final int moodBefore;

  /// Mood after using the app (1-5).
  final int moodAfter;

  /// Duration of the session in seconds.
  final int sessionDurationSeconds;

  EmotionEntry({
    required this.timestamp,
    required this.packageName,
    required this.appName,
    required this.moodBefore,
    required this.moodAfter,
    required this.sessionDurationSeconds,
  });

  /// Mood change: positive = improved, negative = worsened.
  int get moodChange => moodAfter - moodBefore;

  Map<String, dynamic> toMap() => {
        'timestamp': timestamp.millisecondsSinceEpoch,
        'packageName': packageName,
        'appName': appName,
        'moodBefore': moodBefore,
        'moodAfter': moodAfter,
        'sessionDurationSeconds': sessionDurationSeconds,
      };

  factory EmotionEntry.fromMap(Map<dynamic, dynamic> map) {
    return EmotionEntry(
      timestamp:
          DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
      packageName: map['packageName'] as String? ?? '',
      appName: map['appName'] as String? ?? '',
      moodBefore: map['moodBefore'] as int? ?? 3,
      moodAfter: map['moodAfter'] as int? ?? 3,
      sessionDurationSeconds: map['sessionDurationSeconds'] as int? ?? 0,
    );
  }
}

/// Aggregated emotion correlation per app.
class AppEmotionCorrelation {
  final String packageName;
  final String appName;
  final int totalCheckins;
  final double avgMoodBefore;
  final double avgMoodAfter;
  final double avgMoodChange;
  final double worsenedPercentage; // fraction of times mood decreased

  AppEmotionCorrelation({
    required this.packageName,
    required this.appName,
    required this.totalCheckins,
    required this.avgMoodBefore,
    required this.avgMoodAfter,
    required this.avgMoodChange,
    required this.worsenedPercentage,
  });

  String get impactLabel {
    if (avgMoodChange > 0.3) return 'Mood Booster 😊';
    if (avgMoodChange < -0.3) return 'Mood Drainer 😔';
    return 'Neutral 😐';
  }
}
