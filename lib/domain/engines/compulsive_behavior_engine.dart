import '../../core/constants.dart';
import '../../core/utils/math_utils.dart';
import '../../data/models/compulsive_result.dart';
import '../../data/models/usage_event.dart';

/// Engine 1 – Compulsive Behavior Engine.
///
/// Computes:
/// - Toggle Velocity (app switches per minute)
/// - Micro Burst Ratio (fraction of sessions < 15 sec)
/// - Phantom Vibration Rate (unlocks with no notification)
/// - Social Pressure Index (notification-triggered opens vs self-initiated)
class CompulsiveBehaviorEngine {
  CompulsiveResult compute({
    required List<UsageEvent> events,
    required int totalUnlocks,
    required int notificationCount,
    required int phantomUnlocks,
  }) {
    if (events.isEmpty) return CompulsiveResult.empty();

    final sorted = List<UsageEvent>.from(events)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    // ── Toggle Velocity ───────────────────────────────────────
    final toggleVelocity = _toggleVelocity(sorted);

    // ── Micro Burst Ratio ─────────────────────────────────────
    final microBurstRatio = _microBurstRatio(sorted);

    // ── Phantom Vibration Rate ────────────────────────────────
    final phantomRate = totalUnlocks > 0
        ? (phantomUnlocks / totalUnlocks).clamp(0.0, 1.0)
        : 0.0;

    // ── Social Pressure Index ─────────────────────────────────
    // Notification-triggered opens are estimated from notification
    // count vs total events within the trigger window.
    final totalAppOpens = sorted.length;
    final notificationTriggered =
        _estimateNotificationTriggeredOpens(sorted, notificationCount);
    final socialPressureIndex = totalAppOpens > 0
        ? (notificationTriggered / totalAppOpens).clamp(0.0, 1.0)
        : 0.0;
    final intentionalRate = 1.0 - socialPressureIndex;

    // ── Overall Compulsive Score ──────────────────────────────
    final normToggle = MathUtils.normalize(
        toggleVelocity, DAIConstants.maxTogglesPerMinute);
    final compulsiveScore = (0.25 * normToggle +
            0.20 * microBurstRatio +
            0.25 * phantomRate +
            0.30 * socialPressureIndex) *
        100;

    return CompulsiveResult(
      toggleVelocity: toggleVelocity,
      microBurstRatio: microBurstRatio,
      phantomVibrationRate: phantomRate,
      phantomUnlockCount: phantomUnlocks,
      totalUnlocks: totalUnlocks,
      intentionalUsageRate: intentionalRate,
      socialPressureIndex: socialPressureIndex,
      notificationTriggeredOpens: notificationTriggered,
      totalAppOpens: totalAppOpens,
      compulsiveScore: compulsiveScore.clamp(0.0, 100.0),
    );
  }

  double _toggleVelocity(List<UsageEvent> events) {
    if (events.length < 2) return 0;
    int switches = 0;
    for (int i = 1; i < events.length; i++) {
      if (events[i].packageName != events[i - 1].packageName) switches++;
    }
    final spanMin =
        (events.last.timestamp - events.first.timestamp) / 60000.0;
    return spanMin > 0 ? switches / spanMin : 0;
  }

  double _microBurstRatio(List<UsageEvent> events) {
    if (events.length < 2) return 0;
    int total = 0, micro = 0;
    for (int i = 0; i < events.length - 1; i++) {
      final gap = (events[i + 1].timestamp - events[i].timestamp) / 1000.0;
      if (gap > 0 && gap < 300) {
        total++;
        if (gap < DAIConstants.microBurstSeconds) micro++;
      }
    }
    return total > 0 ? micro / total : 0;
  }

  /// Estimate how many app opens were triggered by notifications.
  /// Heuristic: if notification count is high relative to app opens,
  /// more opens are likely notification-driven.
  int _estimateNotificationTriggeredOpens(
      List<UsageEvent> events, int notificationCount) {
    if (notificationCount == 0) return 0;
    // Rough estimate: each notification triggers ~0.6 of an app open
    final estimated = (notificationCount * 0.6).round();
    return estimated.clamp(0, events.length);
  }
}
