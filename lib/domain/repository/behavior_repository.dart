import '../../data/local/hive_storage.dart';
import '../../data/models/behavioral_graph_result.dart';
import '../../data/models/behavioral_snapshot.dart';
import '../../data/models/cognitive_debt_result.dart';
import '../../data/models/cognitive_result.dart';
import '../../data/models/compulsive_result.dart';
import '../../data/models/dai_result.dart';
import '../../data/models/digital_personality.dart';
import '../../data/models/drift_result.dart';
import '../../data/models/emotion_entry.dart';
import '../../data/models/forecast_result.dart';
import '../../data/models/prediction_result.dart';
import '../../data/services/notification_service.dart';
import '../../data/services/usage_channel_service.dart';
import '../engines/behavioral_drift_engine.dart';
import '../engines/behavioral_graph_engine.dart';
import '../engines/cognitive_debt_engine.dart';
import '../engines/cognitive_engine.dart';
import '../engines/compulsive_behavior_engine.dart';
import '../engines/dai_engine.dart';
import '../engines/feature_engine.dart';
import '../engines/forecasting_engine.dart';
import '../engines/intervention_engine.dart';
import '../engines/loop_detection_engine.dart';
import '../engines/personality_engine.dart';

/// Orchestrates the full DAI 2.0 Behavioral Operating System pipeline.
class BehaviorRepository {
  final UsageChannelService _usageService;
  final HiveStorage _storage;
  final NotificationService _notificationService;

  // ── Original Engines ────────────────────────────────────────
  final FeatureEngine _featureEngine = FeatureEngine();
  final DAIEngine _daiEngine = DAIEngine();
  final CognitiveEngine _cognitiveEngine = CognitiveEngine();
  final LoopDetectionEngine _loopEngine = LoopDetectionEngine();
  final InterventionEngine _interventionEngine = InterventionEngine();
  final PersonalityEngine _personalityEngine = PersonalityEngine();

  // ── New Behavioral OS Engines ───────────────────────────────
  final CompulsiveBehaviorEngine _compulsiveEngine =
      CompulsiveBehaviorEngine();
  final CognitiveDebtEngine _cognitiveDebtEngine = CognitiveDebtEngine();
  final BehavioralGraphEngine _graphEngine = BehavioralGraphEngine();
  final ForecastingEngine _forecastEngine = ForecastingEngine();
  final BehavioralDriftEngine _driftEngine = BehavioralDriftEngine();

  BehaviorRepository({
    required UsageChannelService usageService,
    required HiveStorage storage,
    required NotificationService notificationService,
  })  : _usageService = usageService,
        _storage = storage,
        _notificationService = notificationService {
    _loadEngineStates();
  }

  void _loadEngineStates() {
    // Load cognitive debt state
    final debtState = _storage.getEngineState('cognitive_debt');
    if (debtState != null) {
      _cognitiveDebtEngine.loadState(
        previousDebt: (debtState['accumulatedDebt'] as num?)?.toDouble() ?? 0,
        lastCompound: debtState['lastCompoundTime'] != null
            ? DateTime.fromMillisecondsSinceEpoch(
                debtState['lastCompoundTime'] as int)
            : null,
        lastIntensiveEnd: debtState['lastIntensiveSessionEnd'] != null
            ? DateTime.fromMillisecondsSinceEpoch(
                debtState['lastIntensiveSessionEnd'] as int)
            : null,
      );
    }

    // Load forecasting engine state
    final forecastState = _storage.getEngineState('forecasting');
    if (forecastState != null) {
      _forecastEngine.loadState(
        longestStreak:
            (forecastState['longestStreakMinutes'] as num?)?.toDouble() ?? 0,
        streakHistory: (forecastState['streakHistory'] as List<dynamic>?)
            ?.map((e) => (e as num).toDouble())
            .toList(),
        lastPickup: forecastState['lastPickupTime'] != null
            ? DateTime.fromMillisecondsSinceEpoch(
                forecastState['lastPickupTime'] as int)
            : null,
      );
    }

    // Load drift baselines
    final baselines = _storage.getDriftBaselines();
    if (baselines.isNotEmpty) {
      _driftEngine.loadBaselines(baselines);
    }

    final driftState = _storage.getEngineState('drift');
    if (driftState != null) {
      final history = (driftState['driftHistory'] as List<dynamic>?)
          ?.map((e) => (e as num).toDouble())
          .toList();
      if (history != null) _driftEngine.loadDriftHistory(history);
    }
  }

  // ── Full pipeline ──────────────────────────────────────────

  Future<AnalysisResult> runFullAnalysis() async {
    // 1. Collect raw usage data
    final events = await _usageService.getUsageEvents(hours: 1);
    final unlockCount = await _usageService.getUnlockCount();
    final notificationCount = await _usageService.getNotificationCount();
    final phantomUnlocks = await _usageService.getPhantomUnlockCount();
    final dailyScreenMinutes =
        await _usageService.getDailyScreenTimeMinutes();

    // Store daily screen time
    if (dailyScreenMinutes > 0) {
      await _storage.saveDailyScreenMinutes(dailyScreenMinutes);
    }

    // App‑name map for display
    final appNames = <String, String>{};
    for (final e in events) {
      appNames[e.packageName] = e.appName;
    }

    // Persist events
    await _storage.saveEvents(events);

    // 2. Historical snapshots
    final history =
        _storage.getSnapshots(within: const Duration(hours: 6));
    final historicalScores = history.map((s) => s.daiScore).toList();

    // 3. Feature extraction (original)
    final features = _featureEngine.compute(
      events,
      unlockCount: unlockCount,
      historicalScores: historicalScores,
    );

    // 4. DAI score
    final dai = _daiEngine.compute(features, appNames);

    // 5. Cognitive Strain (original)
    final cognitive = _cognitiveEngine.compute(features);

    // 6. Loop detection (original)
    final loops = _loopEngine.detectLoops(events);
    final loopScore = _loopEngine.computeLoopScore(events);

    // ══════════════════════════════════════════════════════════
    // ENGINE 1 — Compulsive Behavior
    // ══════════════════════════════════════════════════════════
    final compulsive = _compulsiveEngine.compute(
      events: events,
      totalUnlocks: unlockCount,
      notificationCount: notificationCount,
      phantomUnlocks: phantomUnlocks,
    );

    // ══════════════════════════════════════════════════════════
    // ENGINE 2 — Cognitive Debt
    // ══════════════════════════════════════════════════════════
    final cognitiveDebt = _cognitiveDebtEngine.compute(
      events: events,
      features: features,
      strainIndex: cognitive.strainIndex,
    );
    await _storage.saveEngineState(
        'cognitive_debt', _cognitiveDebtEngine.getState());

    // ══════════════════════════════════════════════════════════
    // ENGINE 3 — Behavioral Graph
    // ══════════════════════════════════════════════════════════
    final graphResult = _graphEngine.compute(
      events: events,
      appNames: appNames,
    );

    // ══════════════════════════════════════════════════════════
    // ENGINE 4 — Forecasting (Prediction + Withdrawal + Projection)
    // ══════════════════════════════════════════════════════════
    final avgScreenMin = _storage.getAvgDailyScreenMinutes();
    final forecast = _forecastEngine.compute(
      snapshots: history,
      events: events,
      avgDailyScreenMinutes:
          dailyScreenMinutes > 0 ? dailyScreenMinutes : avgScreenMin,
    );
    await _storage.saveEngineState(
        'forecasting', _forecastEngine.getState());

    // ══════════════════════════════════════════════════════════
    // ENGINE 5 — Behavioral Drift
    // ══════════════════════════════════════════════════════════
    final currentWeekSnapshots =
        _storage.getSnapshots(within: const Duration(days: 7));
    final longHistory =
        _storage.getSnapshots(within: const Duration(days: 30));
    final drift = _driftEngine.compute(
      currentWeekSnapshots: currentWeekSnapshots,
      historicalSnapshots: longHistory,
    );
    await _storage.saveEngineState('drift', _driftEngine.getState());

    // 7. Intervention check
    final intervention = _interventionEngine.evaluate(
      dai: dai,
      cognitive: cognitive,
      prediction: forecast.toPredictionResult(),
      loops: loops,
    );

    // 8. Personality
    final personality = _personalityEngine.classify(currentWeekSnapshots);

    // 9. Persist snapshot
    final snapshot = BehavioralSnapshot(
      timestamp: DateTime.now(),
      toggleVelocity: features.toggleVelocity,
      microBurstRatio: features.microBurstRatio,
      circadianRisk: features.circadianRisk,
      repetitionLoopScore: features.repetitionLoopScore,
      trendSlope: features.trendSlope,
      unlockDensity: features.unlockDensity,
      daiScore: dai.score,
      cognitiveStrainIndex: cognitive.strainIndex,
      compulsiveLoopScore: loopScore,
    );
    await _storage.saveSnapshot(snapshot);

    // 10. Fire notification if needed
    if (intervention != null &&
        intervention.level.index >= InterventionLevel.moderate.index) {
      await _notificationService.showInterventionNotification(
        title: intervention.title,
        body: intervention.message,
      );
    }

    // Drift alert notification
    if (drift.isDriftAlert) {
      await _notificationService.showInterventionNotification(
        title: '⚠️ Behavioral Drift Detected',
        body:
            'Your behavior this week is ${drift.driftPercentage.toStringAsFixed(0)}% '
            'different from your normal pattern. ${drift.driftLabel}.',
        id: 99,
      );
    }

    return AnalysisResult(
      dai: dai,
      cognitive: cognitive,
      forecast: forecast,
      personality: personality,
      loops: loops,
      loopScore: loopScore,
      intervention: intervention,
      features: features,
      recentSnapshots: history,
      compulsive: compulsive,
      cognitiveDebt: cognitiveDebt,
      graphResult: graphResult,
      drift: drift,
    );
  }

  // ── Helpers ─────────────────────────────────────────────────

  Future<bool> checkPermission() => _usageService.isPermissionGranted();
  Future<void> requestPermission() => _usageService.openUsageSettings();

  List<BehavioralSnapshot> getHistory({Duration? within}) =>
      _storage.getSnapshots(within: within);

  // ── Emotion Mapping ─────────────────────────────────────────

  Future<void> saveEmotionEntry(EmotionEntry entry) =>
      _storage.saveEmotionEntry(entry);

  List<EmotionEntry> getEmotionEntries({Duration? within}) =>
      _storage.getEmotionEntries(within: within);

  /// Get aggregated emotion correlations per app.
  List<AppEmotionCorrelation> getEmotionCorrelations() {
    final entries = _storage.getEmotionEntries(
        within: const Duration(days: 30));
    if (entries.isEmpty) return [];

    final perApp = <String, List<EmotionEntry>>{};
    for (final e in entries) {
      perApp.putIfAbsent(e.packageName, () => []).add(e);
    }

    return perApp.entries
        .where((e) => e.value.length >= 3) // need at least 3 check-ins
        .map((e) {
      final checkins = e.value;
      final avgBefore =
          checkins.map((c) => c.moodBefore).reduce((a, b) => a + b) /
              checkins.length;
      final avgAfter =
          checkins.map((c) => c.moodAfter).reduce((a, b) => a + b) /
              checkins.length;
      final avgChange =
          checkins.map((c) => c.moodChange).reduce((a, b) => a + b) /
              checkins.length;
      final worsenedCount =
          checkins.where((c) => c.moodChange < 0).length;

      return AppEmotionCorrelation(
        packageName: e.key,
        appName: checkins.first.appName,
        totalCheckins: checkins.length,
        avgMoodBefore: avgBefore,
        avgMoodAfter: avgAfter,
        avgMoodChange: avgChange,
        worsenedPercentage: worsenedCount / checkins.length,
      );
    }).toList()
      ..sort((a, b) => a.avgMoodChange.compareTo(b.avgMoodChange));
  }
}

/// Aggregated result of one full analysis cycle.
class AnalysisResult {
  final DAIResult dai;
  final CognitiveResult cognitive;
  final ForecastResult forecast;
  final DigitalPersonality personality;
  final List<LoopPattern> loops;
  final double loopScore;
  final Intervention? intervention;
  final FeatureVector features;
  final List<BehavioralSnapshot> recentSnapshots;

  // ── New Behavioral OS Results ───────────────────────────────
  final CompulsiveResult compulsive;
  final CognitiveDebtResult cognitiveDebt;
  final BehavioralGraphResult graphResult;
  final DriftResult drift;

  AnalysisResult({
    required this.dai,
    required this.cognitive,
    required this.forecast,
    required this.personality,
    required this.loops,
    required this.loopScore,
    required this.intervention,
    required this.features,
    required this.recentSnapshots,
    required this.compulsive,
    required this.cognitiveDebt,
    required this.graphResult,
    required this.drift,
  });
}
