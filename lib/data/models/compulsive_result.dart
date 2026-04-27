/// Output of Engine 1 – Compulsive Behavior Engine.
class CompulsiveResult {
  /// App switches per minute.
  final double toggleVelocity;

  /// Fraction of sessions < 15 seconds.
  final double microBurstRatio;

  /// Phantom unlocks / total unlocks (0–1).
  final double phantomVibrationRate;

  /// Number of phantom unlocks detected.
  final int phantomUnlockCount;

  /// Total unlocks in the window.
  final int totalUnlocks;

  /// Fraction of sessions that were self-initiated (0–1).
  final double intentionalUsageRate;

  /// Fraction of sessions triggered by notifications (0–1).
  final double socialPressureIndex;

  /// Number of notification-triggered opens.
  final int notificationTriggeredOpens;

  /// Total app opens.
  final int totalAppOpens;

  /// Overall compulsive score (0–100).
  final double compulsiveScore;

  CompulsiveResult({
    required this.toggleVelocity,
    required this.microBurstRatio,
    required this.phantomVibrationRate,
    required this.phantomUnlockCount,
    required this.totalUnlocks,
    required this.intentionalUsageRate,
    required this.socialPressureIndex,
    required this.notificationTriggeredOpens,
    required this.totalAppOpens,
    required this.compulsiveScore,
  });

  Map<String, dynamic> toMap() => {
        'toggleVelocity': toggleVelocity,
        'microBurstRatio': microBurstRatio,
        'phantomVibrationRate': phantomVibrationRate,
        'phantomUnlockCount': phantomUnlockCount,
        'totalUnlocks': totalUnlocks,
        'intentionalUsageRate': intentionalUsageRate,
        'socialPressureIndex': socialPressureIndex,
        'notificationTriggeredOpens': notificationTriggeredOpens,
        'totalAppOpens': totalAppOpens,
        'compulsiveScore': compulsiveScore,
      };

  factory CompulsiveResult.fromMap(Map<dynamic, dynamic> map) {
    return CompulsiveResult(
      toggleVelocity: (map['toggleVelocity'] as num?)?.toDouble() ?? 0,
      microBurstRatio: (map['microBurstRatio'] as num?)?.toDouble() ?? 0,
      phantomVibrationRate:
          (map['phantomVibrationRate'] as num?)?.toDouble() ?? 0,
      phantomUnlockCount: (map['phantomUnlockCount'] as int?) ?? 0,
      totalUnlocks: (map['totalUnlocks'] as int?) ?? 0,
      intentionalUsageRate:
          (map['intentionalUsageRate'] as num?)?.toDouble() ?? 1.0,
      socialPressureIndex:
          (map['socialPressureIndex'] as num?)?.toDouble() ?? 0,
      notificationTriggeredOpens:
          (map['notificationTriggeredOpens'] as int?) ?? 0,
      totalAppOpens: (map['totalAppOpens'] as int?) ?? 0,
      compulsiveScore: (map['compulsiveScore'] as num?)?.toDouble() ?? 0,
    );
  }

  static CompulsiveResult empty() => CompulsiveResult(
        toggleVelocity: 0,
        microBurstRatio: 0,
        phantomVibrationRate: 0,
        phantomUnlockCount: 0,
        totalUnlocks: 0,
        intentionalUsageRate: 1.0,
        socialPressureIndex: 0,
        notificationTriggeredOpens: 0,
        totalAppOpens: 0,
        compulsiveScore: 0,
      );
}
