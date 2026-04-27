import 'package:hive_flutter/hive_flutter.dart';

import '../models/behavioral_snapshot.dart';
import '../models/drift_result.dart';
import '../models/emotion_entry.dart';
import '../models/usage_event.dart';

/// Hive‑backed local persistence for usage events and behavioural snapshots.
class HiveStorage {
  static const String _snapshotBox = 'snapshots';
  static const String _eventsBox = 'events';
  static const String _settingsBox = 'settings';
  static const String _emotionsBox = 'emotions';
  static const String _engineStateBox = 'engine_state';

  late Box<dynamic> _snapshots;
  late Box<dynamic> _events;
  late Box<dynamic> _settings;
  late Box<dynamic> _emotions;
  late Box<dynamic> _engineState;

  Future<void> init() async {
    await Hive.initFlutter();
    _snapshots = await Hive.openBox(_snapshotBox);
    _events = await Hive.openBox(_eventsBox);
    _settings = await Hive.openBox(_settingsBox);
    _emotions = await Hive.openBox(_emotionsBox);
    _engineState = await Hive.openBox(_engineStateBox);
  }

  // ── Snapshots ───────────────────────────────────────────────────

  Future<void> saveSnapshot(BehavioralSnapshot snapshot) async {
    final key = snapshot.timestamp.millisecondsSinceEpoch.toString();
    await _snapshots.put(key, snapshot.toMap());
    await _pruneOldData(_snapshots, const Duration(days: 30));
  }

  List<BehavioralSnapshot> getSnapshots({Duration? within}) {
    final cutoff = within != null
        ? DateTime.now().subtract(within).millisecondsSinceEpoch
        : 0;

    final results = <BehavioralSnapshot>[];
    for (final key in _snapshots.keys) {
      final raw = _snapshots.get(key);
      if (raw != null) {
        final map = Map<dynamic, dynamic>.from(raw as Map);
        final snap = BehavioralSnapshot.fromMap(map);
        if (snap.timestamp.millisecondsSinceEpoch >= cutoff) {
          results.add(snap);
        }
      }
    }
    results.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return results;
  }

  // ── Usage events ────────────────────────────────────────────────

  Future<void> saveEvents(List<UsageEvent> events) async {
    final batch = <String, Map<String, dynamic>>{};
    for (final e in events) {
      batch['${e.timestamp}_${e.packageName}'] = e.toMap();
    }
    await _events.putAll(batch);
    await _pruneOldData(_events, const Duration(days: 7));
  }

  List<UsageEvent> getEvents({Duration? within}) {
    final cutoff = within != null
        ? DateTime.now().subtract(within).millisecondsSinceEpoch
        : 0;

    final results = <UsageEvent>[];
    for (final key in _events.keys) {
      final raw = _events.get(key);
      if (raw != null) {
        final map = Map<dynamic, dynamic>.from(raw as Map);
        final event = UsageEvent.fromMap(map);
        if (event.timestamp >= cutoff) {
          results.add(event);
        }
      }
    }
    results.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return results;
  }

  // ── Settings / unlock count ─────────────────────────────────────

  Future<void> saveSetting(String key, dynamic value) async {
    await _settings.put(key, value);
  }

  dynamic getSetting(String key, {dynamic defaultValue}) {
    return _settings.get(key, defaultValue: defaultValue);
  }

  Future<void> incrementUnlockCount() async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final key = 'unlocks_$today';
    final current = _settings.get(key, defaultValue: 0) as int;
    await _settings.put(key, current + 1);
  }

  int getUnlockCount({Duration? within}) {
    if (within == null) {
      final today = DateTime.now().toIso8601String().substring(0, 10);
      return _settings.get('unlocks_$today', defaultValue: 0) as int;
    }
    int total = 0;
    final now = DateTime.now();
    for (int d = 0; d <= within.inDays; d++) {
      final date =
          now.subtract(Duration(days: d)).toIso8601String().substring(0, 10);
      total += (_settings.get('unlocks_$date', defaultValue: 0) as int);
    }
    return total;
  }

  // ── Pruning ─────────────────────────────────────────────────────

  Future<void> _pruneOldData(Box<dynamic> box, Duration maxAge) async {
    final cutoff =
        DateTime.now().subtract(maxAge).millisecondsSinceEpoch;
    final keysToRemove = <dynamic>[];
    for (final key in box.keys) {
      final raw = box.get(key);
      if (raw is Map && raw['timestamp'] != null) {
        if ((raw['timestamp'] as int) < cutoff) {
          keysToRemove.add(key);
        }
      }
    }
    if (keysToRemove.isNotEmpty) {
      await box.deleteAll(keysToRemove);
    }
  }

  // ── Emotion Entries ─────────────────────────────────────────────

  Future<void> saveEmotionEntry(EmotionEntry entry) async {
    final key = '${entry.timestamp.millisecondsSinceEpoch}_${entry.packageName}';
    await _emotions.put(key, entry.toMap());
    await _pruneOldData(_emotions, const Duration(days: 90));
  }

  List<EmotionEntry> getEmotionEntries({Duration? within}) {
    final cutoff = within != null
        ? DateTime.now().subtract(within).millisecondsSinceEpoch
        : 0;

    final results = <EmotionEntry>[];
    for (final key in _emotions.keys) {
      final raw = _emotions.get(key);
      if (raw != null) {
        final map = Map<dynamic, dynamic>.from(raw as Map);
        final entry = EmotionEntry.fromMap(map);
        if (entry.timestamp.millisecondsSinceEpoch >= cutoff) {
          results.add(entry);
        }
      }
    }
    results.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return results;
  }

  // ── Engine State Persistence ────────────────────────────────────

  Future<void> saveEngineState(String engineKey, Map<String, dynamic> state) async {
    await _engineState.put(engineKey, state);
  }

  Map<String, dynamic>? getEngineState(String engineKey) {
    final raw = _engineState.get(engineKey);
    if (raw == null) return null;
    return Map<String, dynamic>.from(raw as Map);
  }

  // ── Drift Baselines ────────────────────────────────────────────

  Future<void> saveDriftBaselines(List<BehavioralFingerprint> baselines) async {
    await _engineState.put(
      'drift_baselines',
      baselines.map((b) => b.toMap()).toList(),
    );
  }

  List<BehavioralFingerprint> getDriftBaselines() {
    final raw = _engineState.get('drift_baselines');
    if (raw == null) return [];
    final list = List<dynamic>.from(raw as List);
    return list
        .map((m) => BehavioralFingerprint.fromMap(
            Map<dynamic, dynamic>.from(m as Map)))
        .toList();
  }

  // ── Notification Count ──────────────────────────────────────────

  Future<void> incrementNotificationCount() async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final key = 'notifications_$today';
    final current = _settings.get(key, defaultValue: 0) as int;
    await _settings.put(key, current + 1);
  }

  int getNotificationCount({Duration? within}) {
    if (within == null) {
      final today = DateTime.now().toIso8601String().substring(0, 10);
      return _settings.get('notifications_$today', defaultValue: 0) as int;
    }
    int total = 0;
    final now = DateTime.now();
    for (int d = 0; d <= within.inDays; d++) {
      final date =
          now.subtract(Duration(days: d)).toIso8601String().substring(0, 10);
      total += (_settings.get('notifications_$date', defaultValue: 0) as int);
    }
    return total;
  }

  // ── Phantom Unlock Count ────────────────────────────────────────

  Future<void> incrementPhantomUnlockCount() async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final key = 'phantom_unlocks_$today';
    final current = _settings.get(key, defaultValue: 0) as int;
    await _settings.put(key, current + 1);
  }

  int getPhantomUnlockCount({Duration? within}) {
    if (within == null) {
      final today = DateTime.now().toIso8601String().substring(0, 10);
      return _settings.get('phantom_unlocks_$today', defaultValue: 0) as int;
    }
    int total = 0;
    final now = DateTime.now();
    for (int d = 0; d <= within.inDays; d++) {
      final date =
          now.subtract(Duration(days: d)).toIso8601String().substring(0, 10);
      total +=
          (_settings.get('phantom_unlocks_$date', defaultValue: 0) as int);
    }
    return total;
  }

  // ── Daily Screen Time Tracking ──────────────────────────────────

  Future<void> saveDailyScreenMinutes(double minutes) async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    await _settings.put('screen_minutes_$today', minutes);
  }

  double getAvgDailyScreenMinutes({int days = 7}) {
    double total = 0;
    int count = 0;
    final now = DateTime.now();
    for (int d = 0; d < days; d++) {
      final date =
          now.subtract(Duration(days: d)).toIso8601String().substring(0, 10);
      final val = _settings.get('screen_minutes_$date');
      if (val != null) {
        total += (val as num).toDouble();
        count++;
      }
    }
    return count > 0 ? total / count : 270; // default ~4.5 hrs
  }
}
