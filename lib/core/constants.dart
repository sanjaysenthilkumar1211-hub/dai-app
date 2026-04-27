/// Central constants for DAI 2.0 – Behavioral Operating System.
class DAIConstants {
  DAIConstants._();

  // ── Time windows ──────────────────────────────────────────────
  static const int rollingWindowMinutes = 60;
  static const int predictionHorizonMinutes = 120;
  static const int collectionIntervalMinutes = 5;

  // ── DAI feature weights (sum = 1.0) ───────────────────────────
  static const double wToggleVelocity = 0.20;
  static const double wMicroBurst = 0.15;
  static const double wCircadian = 0.15;
  static const double wRepetitionLoop = 0.20;
  static const double wTrendSlope = 0.15;
  static const double wUnlockDensity = 0.15;

  // ── Normalization caps ────────────────────────────────────────
  static const double maxTogglesPerMinute = 10.0;
  static const double maxUnlocksPerHour = 30.0;

  // ── Risk thresholds ───────────────────────────────────────────
  static const double highRiskThreshold = 65.0;
  static const double moderateRiskThreshold = 35.0;
  static const double interventionThreshold = 70.0;

  // ── Micro‑burst definition ────────────────────────────────────
  static const int microBurstSeconds = 15;

  // ── Circadian high‑risk band (23:00 – 05:00) ─────────────────
  static const int circadianStartHour = 23;
  static const int circadianEndHour = 5;

  // ── Loop detection ────────────────────────────────────────────
  static const int minLoopLength = 2;
  static const int minLoopRepetitions = 3;

  // ── Engine 1: Compulsive Behavior ─────────────────────────────
  /// Max seconds after unlock to check for phantom unlock (no app opened).
  static const int phantomUnlockWindowSeconds = 10;
  /// Max seconds after notification to count as notification-triggered open.
  static const int notificationTriggerWindowSeconds = 20;

  // ── Engine 2: Cognitive Debt ──────────────────────────────────
  /// Debt added per fragmented session (< 2 min).
  static const double debtPerFragmentedSession = 0.5;
  /// Debt repaid per focused session (> 20 min).
  static const double debtRepaidPerFocusedSession = 1.0;
  /// Compounding rate every 2 hours.
  static const double debtCompoundRate = 1.05;
  /// Compound interval.
  static const Duration debtCompoundInterval = Duration(hours: 2);
  /// Focused session minimum duration in seconds.
  static const int focusedSessionMinSeconds = 1200; // 20 min
  /// Fragmented session max duration in seconds.
  static const int fragmentedSessionMaxSeconds = 120; // 2 min
  /// Context-switch recovery base minutes (research: 23 min).
  static const double recoveryBaseMinutes = 23.0;

  // ── Engine 3: Behavioral Graph ────────────────────────────────
  /// Minimum edge weight to include in graph visualization.
  static const int minEdgeWeight = 2;
  /// Maximum spiral chain length to detect.
  static const int maxSpiralLength = 5;

  // ── Engine 4: Forecasting ─────────────────────────────────────
  /// Average phone usage hours per day (national avg fallback).
  static const double avgDailyUsageHours = 4.5;

  // ── Engine 5: Behavioral Drift ────────────────────────────────
  /// Cosine similarity threshold for drift alert (0 = identical, 1 = opposite).
  static const double driftAlertThreshold = 0.25;
  /// Number of weeks of baseline to maintain.
  static const int baselineWeeks = 4;
}
