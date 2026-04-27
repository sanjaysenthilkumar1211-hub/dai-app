import 'package:flutter/foundation.dart';

import '../../data/models/behavioral_graph_result.dart';
import '../../data/models/behavioral_snapshot.dart';
import '../../data/models/cognitive_debt_result.dart';
import '../../data/models/cognitive_result.dart';
import '../../data/models/compulsive_result.dart';
import '../../data/models/dai_result.dart';
import '../../data/models/digital_personality.dart';
import '../../data/models/drift_result.dart';
import '../../data/models/forecast_result.dart';
import '../../domain/engines/intervention_engine.dart';
import '../../domain/engines/loop_detection_engine.dart';
import '../../domain/repository/behavior_repository.dart';

/// Primary state holder for the dashboard & all child widgets.
class DashboardProvider extends ChangeNotifier {
  final BehaviorRepository _repository;

  DashboardProvider({required BehaviorRepository repository})
      : _repository = repository;

  // ── State ────────────────────────────────────────────────────
  bool _isLoading = false;
  bool _hasPermission = false;
  String? _error;

  DAIResult? _daiResult;
  CognitiveResult? _cognitiveResult;
  ForecastResult? _forecastResult;
  DigitalPersonality? _personality;
  List<LoopPattern> _loops = [];
  double _loopScore = 0;
  Intervention? _intervention;
  List<BehavioralSnapshot> _history = [];

  // ── New Behavioral OS State ──────────────────────────────────
  CompulsiveResult? _compulsiveResult;
  CognitiveDebtResult? _cognitiveDebtResult;
  BehavioralGraphResult? _graphResult;
  DriftResult? _driftResult;

  // ── Getters ──────────────────────────────────────────────────
  bool get isLoading => _isLoading;
  bool get hasPermission => _hasPermission;
  String? get error => _error;
  DAIResult? get daiResult => _daiResult;
  CognitiveResult? get cognitiveResult => _cognitiveResult;
  ForecastResult? get forecastResult => _forecastResult;
  DigitalPersonality? get personality => _personality;
  List<LoopPattern> get loops => _loops;
  double get loopScore => _loopScore;
  Intervention? get intervention => _intervention;
  List<BehavioralSnapshot> get history => _history;

  // New getters
  CompulsiveResult? get compulsiveResult => _compulsiveResult;
  CognitiveDebtResult? get cognitiveDebtResult => _cognitiveDebtResult;
  BehavioralGraphResult? get graphResult => _graphResult;
  DriftResult? get driftResult => _driftResult;

  // ── Legacy compatibility ─────────────────────────────────────
  /// For widgets that still use the old PredictionResult type.
  ForecastResult? get predictionResult => _forecastResult;

  // ── Actions ──────────────────────────────────────────────────

  Future<void> checkPermission() async {
    _hasPermission = await _repository.checkPermission();
    notifyListeners();
  }

  Future<void> requestPermission() async {
    await _repository.requestPermission();
  }

  Future<void> refresh() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _hasPermission = await _repository.checkPermission();
      if (!_hasPermission) {
        _isLoading = false;
        notifyListeners();
        return;
      }

      final result = await _repository.runFullAnalysis();

      _daiResult = result.dai;
      _cognitiveResult = result.cognitive;
      _forecastResult = result.forecast;
      _personality = result.personality;
      _loops = result.loops;
      _loopScore = result.loopScore;
      _intervention = result.intervention;
      _history = result.recentSnapshots;

      // New Behavioral OS results
      _compulsiveResult = result.compulsive;
      _cognitiveDebtResult = result.cognitiveDebt;
      _graphResult = result.graphResult;
      _driftResult = result.drift;

      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
