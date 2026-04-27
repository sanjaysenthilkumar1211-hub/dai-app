/// A single foreground event captured from Android UsageStatsManager.
class UsageEvent {
  final String packageName;
  final String appName;
  final int timestamp; // epoch millis
  final int eventType; // 1 = MOVE_TO_FOREGROUND

  UsageEvent({
    required this.packageName,
    required this.appName,
    required this.timestamp,
    this.eventType = 1,
  });

  DateTime get dateTime => DateTime.fromMillisecondsSinceEpoch(timestamp);

  factory UsageEvent.fromMap(Map<dynamic, dynamic> map) {
    final pkg = map['packageName'] as String? ?? '';
    return UsageEvent(
      packageName: pkg,
      appName: map['appName'] as String? ?? _extractName(pkg),
      timestamp: map['timestamp'] as int? ?? 0,
      eventType: map['eventType'] as int? ?? 1,
    );
  }

  Map<String, dynamic> toMap() => {
        'packageName': packageName,
        'appName': appName,
        'timestamp': timestamp,
        'eventType': eventType,
      };

  static String _extractName(String pkg) {
    if (pkg.isEmpty) return 'Unknown';
    final parts = pkg.split('.');
    final last = parts.last;
    return last[0].toUpperCase() + last.substring(1);
  }
}
