import 'package:flutter/foundation.dart';

import '../../data/models/dai_result.dart';
import '../../data/models/cognitive_debt_result.dart';
import '../../data/models/drift_result.dart';
import '../../data/models/forecast_result.dart';

/// Aggregate visual state derived from all engines.
///
/// Widgets in the Neural UI read this instead of reaching back into
/// individual engine results, keeping the animation layer decoupled
/// from business logic.
class BehaviorVisualState extends ChangeNotifier {
  // ── Backing fields ────────────────────────────────────────────
  String _riskLevel       = 'healthy';
  double _daiScore        = 0;
  double _cognitiveDebt   = 0;
  double _driftLevel      = 0;
  String _forecastTrend   = 'Stable';
  double _predictedRisk   = 0;
  List<double> _recentScores = [];

  // ── Public getters ────────────────────────────────────────────
  String get riskLevel       => _riskLevel;
  double get daiScore        => _daiScore;
  double get cognitiveDebt   => _cognitiveDebt;
  double get driftLevel      => _driftLevel;
  String get forecastTrend   => _forecastTrend;
  double get predictedRisk   => _predictedRisk;
  List<double> get recentScores => List.unmodifiable(_recentScores);

  // ── Convenience derived values ────────────────────────────────

  /// Normalised risk 0‑1 (for glow/halo intensity).
  double get riskIntensity {
    switch (_riskLevel) {
      case 'high':
        return 1.0;
      case 'moderate':
        return 0.55;
      default:
        return 0.2;
    }
  }

  /// Whether the trend is worsening.
  bool get isRising => _forecastTrend.toLowerCase().contains('rising');

  // ── Mutators (called from DashboardProvider after refresh) ────

  /// One‑call update from all engine results.
  void updateFromEngines({
    DAIResult? dai,
    CognitiveDebtResult? cogDebt,
    DriftResult? drift,
    ForecastResult? forecast,
  }) {
    bool changed = false;

    if (dai != null) {
      final rl = dai.riskLevel.name; // healthy / moderate / high
      if (_riskLevel != rl || _daiScore != dai.score) {
        _riskLevel = rl;
        _daiScore  = dai.score;
        changed = true;
      }
    }

    if (cogDebt != null && _cognitiveDebt != cogDebt.currentDebt) {
      _cognitiveDebt = cogDebt.currentDebt;
      changed = true;
    }

    if (drift != null && _driftLevel != drift.driftPercentage) {
      _driftLevel = drift.driftPercentage;
      changed = true;
    }

    if (forecast != null) {
      if (_forecastTrend != forecast.riskTrajectory ||
          _predictedRisk != forecast.predictedRisk2Hr) {
        _forecastTrend = forecast.riskTrajectory;
        _predictedRisk = forecast.predictedRisk2Hr;
        _recentScores  = List.of(forecast.recentScores);
        changed = true;
      }
    }

    if (changed) notifyListeners();
  }

  /// Reset to defaults (e.g. on sign‑out / permission revoke).
  void reset() {
    _riskLevel     = 'healthy';
    _daiScore      = 0;
    _cognitiveDebt = 0;
    _driftLevel    = 0;
    _forecastTrend = 'Stable';
    _predictedRisk = 0;
    _recentScores  = [];
    notifyListeners();
  }
}
