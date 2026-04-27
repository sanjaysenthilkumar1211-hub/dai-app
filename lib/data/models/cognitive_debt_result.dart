/// Output of Engine 2 – Cognitive Load Engine (Debt Ledger).
class CognitiveDebtResult {
  /// Current accumulated cognitive debt.
  final double currentDebt;

  /// Debt added this session.
  final double debtAdded;

  /// Debt repaid this session.
  final double debtRepaid;

  /// Number of fragmented sessions contributing debt.
  final int fragmentedSessions;

  /// Number of focused sessions repaying debt.
  final int focusedSessions;

  /// Current fragmentation score (0–1).
  final double fragmentationScore;

  /// Context-switch recovery time remaining (minutes).
  final double recoveryMinutesRemaining;

  /// Whether recovery timer is active.
  final bool isRecovering;

  /// Time when last intensive session ended.
  final DateTime? lastIntensiveSessionEnd;

  /// Debt severity label.
  final String debtLabel;

  /// Cognitive strain index (from original cognitive engine).
  final double strainIndex;

  CognitiveDebtResult({
    required this.currentDebt,
    required this.debtAdded,
    required this.debtRepaid,
    required this.fragmentedSessions,
    required this.focusedSessions,
    required this.fragmentationScore,
    required this.recoveryMinutesRemaining,
    required this.isRecovering,
    this.lastIntensiveSessionEnd,
    required this.debtLabel,
    required this.strainIndex,
  });

  Map<String, dynamic> toMap() => {
        'currentDebt': currentDebt,
        'debtAdded': debtAdded,
        'debtRepaid': debtRepaid,
        'fragmentedSessions': fragmentedSessions,
        'focusedSessions': focusedSessions,
        'fragmentationScore': fragmentationScore,
        'recoveryMinutesRemaining': recoveryMinutesRemaining,
        'isRecovering': isRecovering,
        'lastIntensiveSessionEnd':
            lastIntensiveSessionEnd?.millisecondsSinceEpoch,
        'debtLabel': debtLabel,
        'strainIndex': strainIndex,
      };

  factory CognitiveDebtResult.fromMap(Map<dynamic, dynamic> map) {
    return CognitiveDebtResult(
      currentDebt: (map['currentDebt'] as num?)?.toDouble() ?? 0,
      debtAdded: (map['debtAdded'] as num?)?.toDouble() ?? 0,
      debtRepaid: (map['debtRepaid'] as num?)?.toDouble() ?? 0,
      fragmentedSessions: (map['fragmentedSessions'] as int?) ?? 0,
      focusedSessions: (map['focusedSessions'] as int?) ?? 0,
      fragmentationScore:
          (map['fragmentationScore'] as num?)?.toDouble() ?? 0,
      recoveryMinutesRemaining:
          (map['recoveryMinutesRemaining'] as num?)?.toDouble() ?? 0,
      isRecovering: (map['isRecovering'] as bool?) ?? false,
      lastIntensiveSessionEnd: map['lastIntensiveSessionEnd'] != null
          ? DateTime.fromMillisecondsSinceEpoch(
              map['lastIntensiveSessionEnd'] as int)
          : null,
      debtLabel: (map['debtLabel'] as String?) ?? 'Debt Free',
      strainIndex: (map['strainIndex'] as num?)?.toDouble() ?? 0,
    );
  }

  static String classifyDebt(double debt) {
    if (debt >= 20) return 'Critical Overload';
    if (debt >= 10) return 'Heavy Debt';
    if (debt >= 5) return 'Moderate Debt';
    if (debt >= 1) return 'Light Debt';
    return 'Debt Free';
  }

  static CognitiveDebtResult empty() => CognitiveDebtResult(
        currentDebt: 0,
        debtAdded: 0,
        debtRepaid: 0,
        fragmentedSessions: 0,
        focusedSessions: 0,
        fragmentationScore: 0,
        recoveryMinutesRemaining: 0,
        isRecovering: false,
        debtLabel: 'Debt Free',
        strainIndex: 0,
      );
}
