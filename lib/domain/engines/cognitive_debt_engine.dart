import 'dart:math' as math;

import '../../core/constants.dart';
import '../../data/models/cognitive_debt_result.dart';
import '../../data/models/usage_event.dart';
import 'feature_engine.dart';

/// Engine 2 – Cognitive Load Engine.
///
/// Tracks:
/// - Cognitive Debt Ledger (accumulates with fragmented sessions, compounds)
/// - Fragmentation Score
/// - Context-Switch Recovery Timer
class CognitiveDebtEngine {
  double _accumulatedDebt = 0;
  DateTime? _lastCompoundTime;
  DateTime? _lastIntensiveSessionEnd;

  /// Current accumulated debt (can be loaded from storage).
  double get currentDebt => _accumulatedDebt;

  /// Load persisted state.
  void loadState({
    double previousDebt = 0,
    DateTime? lastCompound,
    DateTime? lastIntensiveEnd,
  }) {
    _accumulatedDebt = previousDebt;
    _lastCompoundTime = lastCompound;
    _lastIntensiveSessionEnd = lastIntensiveEnd;
  }

  CognitiveDebtResult compute({
    required List<UsageEvent> events,
    required FeatureVector features,
    required double strainIndex,
  }) {
    if (events.isEmpty) {
      return CognitiveDebtResult(
        currentDebt: _accumulatedDebt,
        debtAdded: 0,
        debtRepaid: 0,
        fragmentedSessions: 0,
        focusedSessions: 0,
        fragmentationScore: 0,
        recoveryMinutesRemaining: _computeRecoveryTimer(),
        isRecovering: _isRecovering(),
        lastIntensiveSessionEnd: _lastIntensiveSessionEnd,
        debtLabel: CognitiveDebtResult.classifyDebt(_accumulatedDebt),
        strainIndex: strainIndex,
      );
    }

    final sorted = List<UsageEvent>.from(events)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    // ── Compute session durations ─────────────────────────────
    double debtAdded = 0;
    double debtRepaid = 0;
    int fragmentedCount = 0;
    int focusedCount = 0;

    for (int i = 0; i < sorted.length - 1; i++) {
      final gap = (sorted[i + 1].timestamp - sorted[i].timestamp) / 1000.0;

      if (gap > 0 && gap < 3600) {
        // Fragmented session
        if (gap < DAIConstants.fragmentedSessionMaxSeconds) {
          debtAdded += DAIConstants.debtPerFragmentedSession;
          fragmentedCount++;
        }
        // Focused session
        if (gap >= DAIConstants.focusedSessionMinSeconds) {
          debtRepaid += DAIConstants.debtRepaidPerFocusedSession;
          focusedCount++;
        }
      }
    }

    // ── Apply debt ────────────────────────────────────────────
    _accumulatedDebt += debtAdded;
    _accumulatedDebt -= debtRepaid;
    _accumulatedDebt = math.max(0, _accumulatedDebt);

    // ── Compound interest ─────────────────────────────────────
    final now = DateTime.now();
    if (_lastCompoundTime == null) {
      _lastCompoundTime = now;
    } else {
      final sinceLast = now.difference(_lastCompoundTime!);
      if (sinceLast >= DAIConstants.debtCompoundInterval &&
          _accumulatedDebt > 0) {
        final periods = sinceLast.inMinutes /
            DAIConstants.debtCompoundInterval.inMinutes;
        _accumulatedDebt *=
            math.pow(DAIConstants.debtCompoundRate, periods).toDouble();
        _lastCompoundTime = now;
      }
    }

    // Cap debt at 100
    _accumulatedDebt = _accumulatedDebt.clamp(0.0, 100.0);

    // ── Track intensive session for recovery timer ────────────
    if (features.toggleVelocity > 3.0 || features.microBurstRatio > 0.4) {
      _lastIntensiveSessionEnd = now;
    }

    // ── Fragmentation Score ───────────────────────────────────
    final fragmentationScore = _computeFragmentationScore(sorted);

    return CognitiveDebtResult(
      currentDebt: _accumulatedDebt,
      debtAdded: debtAdded,
      debtRepaid: debtRepaid,
      fragmentedSessions: fragmentedCount,
      focusedSessions: focusedCount,
      fragmentationScore: fragmentationScore,
      recoveryMinutesRemaining: _computeRecoveryTimer(),
      isRecovering: _isRecovering(),
      lastIntensiveSessionEnd: _lastIntensiveSessionEnd,
      debtLabel: CognitiveDebtResult.classifyDebt(_accumulatedDebt),
      strainIndex: strainIndex,
    );
  }

  /// Fragmentation score (0–1) based on how chaotic session switching is.
  double _computeFragmentationScore(List<UsageEvent> sorted) {
    if (sorted.length < 3) return 0;

    int switches = 0;
    int microBursts = 0;
    int total = sorted.length - 1;

    for (int i = 1; i < sorted.length; i++) {
      if (sorted[i].packageName != sorted[i - 1].packageName) switches++;
      final gap = (sorted[i].timestamp - sorted[i - 1].timestamp) / 1000.0;
      if (gap > 0 && gap < DAIConstants.microBurstSeconds) microBursts++;
    }

    final switchRate = total > 0 ? switches / total : 0.0;
    final microRate = total > 0 ? microBursts / total : 0.0;

    return (0.6 * switchRate + 0.4 * microRate).clamp(0.0, 1.0);
  }

  bool _isRecovering() {
    if (_lastIntensiveSessionEnd == null) return false;
    final elapsed =
        DateTime.now().difference(_lastIntensiveSessionEnd!).inMinutes;
    return elapsed < DAIConstants.recoveryBaseMinutes;
  }

  double _computeRecoveryTimer() {
    if (_lastIntensiveSessionEnd == null) return 0;
    final elapsed =
        DateTime.now().difference(_lastIntensiveSessionEnd!).inMinutes;
    final remaining = DAIConstants.recoveryBaseMinutes - elapsed;
    return math.max(0, remaining);
  }

  /// Save state for persistence.
  Map<String, dynamic> getState() => {
        'accumulatedDebt': _accumulatedDebt,
        'lastCompoundTime': _lastCompoundTime?.millisecondsSinceEpoch,
        'lastIntensiveSessionEnd':
            _lastIntensiveSessionEnd?.millisecondsSinceEpoch,
      };
}
